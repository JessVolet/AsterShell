package software

import (
	"context"
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"testing"
	"time"
)

func TestCatalogAndValidation(t *testing.T) {
	var calls []string
	var mu sync.Mutex
	run := func(_ context.Context, name string, args ...string) ([]byte, error) {
		mu.Lock()
		defer mu.Unlock()
		calls = append(calls, name+" "+strings.Join(args, " "))
		return []byte("org.example.Game\tExample\t1.0\tfedora\ninvalid\tBad\n"), nil
	}
	s, err := New(t.TempDir(), run)
	if err != nil {
		t.Fatal(err)
	}
	items, err := s.Catalog(context.Background(), "search", "Example")
	if err != nil || len(items) != 1 || items[0].Remote != "fedora" || items[0].Installation != "user" {
		t.Fatalf("%+v %v", items, err)
	}
	before := len(calls)
	for _, query := range []string{"-x", "a", "a\nb"} {
		if _, err = s.Catalog(context.Background(), "search", query); err == nil {
			t.Fatalf("accepted %q", query)
		}
	}
	for _, args := range [][4]string{{"install", "../bad", "fedora", "system"}, {"install", "org.example.Game", "--evil", "system"}, {"update", "org.example.Game", "", "other"}, {"shell", "", "", ""}} {
		if _, err = s.Start(args[0], args[1], args[2], args[3]); err == nil {
			t.Fatalf("accepted %v", args)
		}
	}
	if len(calls) != before {
		t.Fatal("invalid input reached provider")
	}
}

func TestOperationSurvivesViewAndPersists(t *testing.T) {
	started := make(chan struct{})
	release := make(chan struct{})
	run := func(_ context.Context, name string, args ...string) ([]byte, error) {
		if name != "flatpak" || strings.Join(args, " ") != "install --system --noninteractive fedora org.example.Game" {
			t.Errorf("unexpected command %s %v", name, args)
		}
		close(started)
		<-release
		return nil, nil
	}
	dir := t.TempDir()
	s, err := New(dir, run)
	if err != nil {
		t.Fatal(err)
	}
	op, err := s.Start("install", "org.example.Game", "fedora", "system")
	if err != nil || op.State != "running" || op.ID == "" {
		t.Fatalf("%+v %v", op, err)
	}
	<-started
	queued, err := s.Start("update", "org.example.Game", "", "system")
	if err != nil || queued.State != "queued" {
		t.Fatalf("queue: %+v %v", queued, err)
	}
	if err := s.Cancel(queued.ID); err != nil {
		t.Fatal(err)
	}
	data, err := os.ReadFile(filepath.Join(dir, "operations.json"))
	if err != nil || !strings.Contains(string(data), op.ID) {
		t.Fatal("intent not persisted")
	}
	close(release)
	deadline := time.Now().Add(3 * time.Second)
	for s.Operations()[0].State == "running" && time.Now().Before(deadline) {
		time.Sleep(time.Millisecond)
	}
	if s.Operations()[0].State != "succeeded" {
		t.Fatal(s.Operations())
	}
	restored, err := New(dir, run)
	if err != nil || restored.Operations()[0].State != "succeeded" {
		t.Fatalf("restore: %v", err)
	}
}

func TestQueueRunsSequentially(t *testing.T) {
	started := make(chan string, 3)
	release := make(chan struct{})
	s, err := New(t.TempDir(), func(_ context.Context, _ string, args ...string) ([]byte, error) {
		started <- args[len(args)-1]
		<-release
		return nil, nil
	})
	if err != nil {
		t.Fatal(err)
	}
	first, err := s.Start("update", "org.example.First", "", "system")
	if err != nil {
		t.Fatal(err)
	}
	<-started
	second, err := s.Start("update", "org.example.Second", "", "system")
	if err != nil || second.State != "queued" {
		t.Fatalf("%+v %v", second, err)
	}
	select {
	case <-started:
		t.Fatal("concurrent execution")
	default:
	}
	release <- struct{}{}
	select {
	case id := <-started:
		if id != "org.example.Second" {
			t.Fatal(id)
		}
	case <-time.After(3 * time.Second):
		t.Fatal("queue stalled")
	}
	release <- struct{}{}
	deadline := time.Now().Add(3 * time.Second)
	for s.Operations()[1].State == "running" && time.Now().Before(deadline) {
		time.Sleep(time.Millisecond)
	}
	if ops := s.Operations(); ops[0].ID != first.ID || ops[0].State != "succeeded" || ops[1].State != "succeeded" {
		t.Fatal(ops)
	}
}

func TestInterruptedAndFailedOperations(t *testing.T) {
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "operations.json"), []byte(`[{"id":"old","state":"running"}]`), 0600); err != nil {
		t.Fatal(err)
	}
	var once sync.Once
	done := make(chan struct{})
	s, err := New(dir, func(context.Context, string, ...string) ([]byte, error) {
		once.Do(func() { close(done) })
		return nil, errors.New("provider failed")
	})
	if err != nil || s.Operations()[0].State != "unknown" {
		t.Fatalf("restore: %v", err)
	}
	if _, err = s.Start("atomic-upgrade", "", "", ""); err != nil {
		t.Fatal(err)
	}
	<-done
	deadline := time.Now().Add(3 * time.Second)
	for s.Operations()[1].State == "running" && time.Now().Before(deadline) {
		time.Sleep(time.Millisecond)
	}
	if op := s.Operations()[1]; op.State != "failed" || !strings.Contains(op.Message, "provider failed") {
		t.Fatal(op)
	}
}

func TestCachedUpdatesAndPartialResults(t *testing.T) {
	run := func(_ context.Context, _ string, args ...string) ([]byte, error) {
		if args[0] == "list" {
			return []byte("org.example.Game\tGame\t1\tfedora\tsystem\taaa\tbbb\norg.example.Other\tOther\t1\tfedora\tsystem\x09aaa\x09aaa\n"), nil
		}
		if args[1] == "--system" {
			return nil, errors.New("authorization required")
		}
		return []byte("org.example.Game\tGame\t2\tflathub\n"), nil
	}
	s, err := New(t.TempDir(), run)
	if err != nil {
		t.Fatal(err)
	}
	cached, err := s.Catalog(context.Background(), "updates-cached", "")
	if err != nil || len(cached) != 1 || cached[0].ID != "org.example.Game" {
		t.Fatalf("%+v %v", cached, err)
	}
	items, err := s.Catalog(context.Background(), "updates", "")
	if err == nil || len(items) != 1 || items[0].Installation != "user" {
		t.Fatalf("%+v %v", items, err)
	}
}

func TestScopedSearchReturnsPartialResultsOnTimeout(t *testing.T) {
	run := func(ctx context.Context, _ string, args ...string) ([]byte, error) {
		if args[1] == "--system" {
			<-ctx.Done()
			return nil, ctx.Err()
		}
		return []byte("org.example.Game\tGame\t1\tflathub\n"), nil
	}
	s, err := New(t.TempDir(), run)
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 50*time.Millisecond)
	defer cancel()
	items, err := s.Catalog(ctx, "search", "Game")
	if err == nil || len(items) != 1 || items[0].Installation != "user" {
		t.Fatalf("%+v %v", items, err)
	}
}

func TestCancelLeavesOutcomeUnknownAndPersists(t *testing.T) {
	dir := t.TempDir()
	started := make(chan struct{})
	s, err := New(dir, func(ctx context.Context, _ string, _ ...string) ([]byte, error) {
		close(started)
		<-ctx.Done()
		return nil, ctx.Err()
	})
	if err != nil {
		t.Fatal(err)
	}
	op, err := s.Start("update", "org.example.Game", "", "user")
	if err != nil {
		t.Fatal(err)
	}
	<-started
	if err = s.Cancel("wrong"); err == nil {
		t.Fatal("accepted unknown operation")
	}
	if err = s.Cancel(op.ID); err != nil {
		t.Fatal(err)
	}
	deadline := time.Now().Add(3 * time.Second)
	for s.Operations()[0].State == "cancelling" && time.Now().Before(deadline) {
		time.Sleep(time.Millisecond)
	}
	if got := s.Operations()[0]; got.State != "unknown" || got.Cancellable {
		t.Fatal(got)
	}
	restored, err := New(dir, nil)
	if err != nil || restored.Operations()[0].State != "unknown" {
		t.Fatalf("restore: %v", err)
	}
}

func TestAtomicCheckDoesNotDeploy(t *testing.T) {
	for _, code := range []int{0, 77, 1} {
		t.Run(strconv.Itoa(code), func(t *testing.T) {
			s, err := New(t.TempDir(), func(_ context.Context, name string, args ...string) ([]byte, error) {
				if name != "rpm-ostree" || strings.Join(args, " ") != "upgrade --check" {
					t.Fatalf("unexpected command: %s %v", name, args)
				}
				if code == 0 {
					return []byte("new deployment"), nil
				}
				return nil, exec.Command("sh", "-c", "exit "+strconv.Itoa(code)).Run()
			})
			if err != nil {
				t.Fatal(err)
			}
			result, err := s.CheckAtomic(context.Background())
			if code == 1 && err == nil {
				t.Fatal("expected failure")
			}
			if code != 1 && (err != nil || result.Available != (code == 0)) {
				t.Fatalf("%+v %v", result, err)
			}
		})
	}
}

func TestCatalogSharesRequestsAndReturnsIndependentSlices(t *testing.T) {
	var mu sync.Mutex
	calls := 0
	started := make(chan struct{}, 2)
	release := make(chan struct{})
	run := func(_ context.Context, _ string, _ ...string) ([]byte, error) {
		mu.Lock()
		calls++
		mu.Unlock()
		started <- struct{}{}
		<-release
		return []byte("org.example.Game\tGame\t1.0\tfedora\n"), nil
	}
	s, err := New(t.TempDir(), run)
	if err != nil {
		t.Fatal(err)
	}
	var wg sync.WaitGroup
	results := make([][]Package, 12)
	for i := range results {
		wg.Add(1)
		go func(i int) {
			defer wg.Done()
			var err error
			results[i], err = s.Catalog(context.Background(), "search", "Game")
			if err != nil {
				t.Errorf("catalog: %v", err)
			}
		}(i)
	}
	<-started
	<-started
	close(release)
	wg.Wait()
	results[0][0].Name = "changed"
	if results[1][0].Name != "Game" {
		t.Fatal("shared result slice")
	}
	cached, err := s.Catalog(context.Background(), "search", "Game")
	if err != nil || cached[0].Name != "Game" {
		t.Fatalf("cache: %v %v", cached, err)
	}
	mu.Lock()
	if calls != 2 {
		t.Errorf("expected two provider calls, got %d", calls)
	}
	mu.Unlock()
	s.invalidateCatalog()
	_, err = s.Catalog(context.Background(), "search", "Game")
	if err != nil {
		t.Fatal(err)
	}
}

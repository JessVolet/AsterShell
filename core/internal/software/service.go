// Package software owns software transactions independently of shell views.
package software

import (
	"bytes"
	"context"
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"sync"
	"time"
)

type Package struct {
	ID           string `json:"id"`
	Name         string `json:"name"`
	Version      string `json:"version"`
	Remote       string `json:"remote"`
	Installation string `json:"installation"`
	Icon         string `json:"icon,omitempty"`
}
type Operation struct {
	ID          string     `json:"id"`
	Kind        string     `json:"kind"`
	AppID       string     `json:"appId"`
	State       string     `json:"state"`
	Message     string     `json:"message"`
	Cancellable bool       `json:"cancellable"`
	Started     time.Time  `json:"started"`
	Finished    *time.Time `json:"finished,omitempty"`
}
type AtomicStatus struct {
	Available bool   `json:"available"`
	Booted    string `json:"booted"`
	Staged    bool   `json:"staged"`
	Error     string `json:"error,omitempty"`
}
type AtomicCheck struct {
	Available bool   `json:"available"`
	Summary   string `json:"summary"`
}

// CheckAtomic queries the deployment source without creating a deployment.
// rpm-ostree uses exit 77 to report that no upgrade is available.
func (s *Service) CheckAtomic(ctx context.Context) (AtomicCheck, error) {
	data, err := s.run(ctx, "rpm-ostree", "upgrade", "--check")
	if err != nil {
		var exit *exec.ExitError
		if !errors.As(err, &exit) || exit.ExitCode() != 77 {
			return AtomicCheck{}, err
		}
		return AtomicCheck{Available: false, Summary: "No hay una actualización disponible."}, nil
	}
	summary := strings.TrimSpace(string(data))
	if len(summary) > 4000 {
		summary = summary[:4000]
	}
	return AtomicCheck{Available: true, Summary: summary}, nil
}

type Snapshot struct {
	Flatpak    bool         `json:"flatpak"`
	Atomic     AtomicStatus `json:"atomic"`
	Operations []Operation  `json:"operations"`
}
type Runner func(context.Context, string, ...string) ([]byte, error)
type queuedJob struct {
	op      Operation
	command string
	args    []string
}
type catalogEntry struct {
	items   []Package
	expires time.Time
}

type catalogFlight struct {
	done  chan struct{}
	items []Package
	err   error
}

type Service struct {
	shelfMu           sync.Mutex
	shelfIndex        []shelfPackage
	shelfExpires      time.Time
	catalogMu         sync.Mutex
	catalogCache      map[string]catalogEntry
	catalogFlights    map[string]*catalogFlight
	catalogSlots      chan struct{}
	catalogGeneration uint64
	mu                sync.Mutex
	dir               string
	run               Runner
	operations        []Operation
	active            bool
	cancel            context.CancelFunc
	activeID          string
	queue             []queuedJob
}

var appID = regexp.MustCompile(`^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z0-9_-]+){2,}$`)
var remoteID = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9._-]*$`)

// boundedBuffer limits diagnostic output even when a command is verbose.
type boundedBuffer struct{ buf bytes.Buffer }

func (b *boundedBuffer) Write(p []byte) (int, error) {
	n := len(p)
	if remaining := (4 << 20) - b.buf.Len(); remaining > 0 {
		if len(p) > remaining {
			p = p[:remaining]
		}
		_, _ = b.buf.Write(p)
	}
	return n, nil
}
func command(ctx context.Context, name string, args ...string) ([]byte, error) {
	cmd := exec.CommandContext(ctx, name, args...)
	var out, stderr boundedBuffer
	cmd.Stdout = &out
	cmd.Stderr = &stderr
	err := cmd.Run()
	if err != nil {
		msg := strings.TrimSpace(stderr.buf.String())
		if len(msg) > 2000 {
			msg = msg[:2000]
		}
		if msg != "" {
			return out.buf.Bytes(), fmt.Errorf("%w: %s", err, msg)
		}
	}
	return out.buf.Bytes(), err
}

func New(dir string, run Runner) (*Service, error) {
	if !filepath.IsAbs(dir) {
		return nil, errors.New("directorio de estado inválido")
	}
	if run == nil {
		run = command
	}
	if err := os.MkdirAll(dir, 0700); err != nil {
		return nil, err
	}
	s := &Service{dir: dir, run: run, operations: []Operation{}}
	data, err := os.ReadFile(filepath.Join(dir, "operations.json"))
	if err != nil && !os.IsNotExist(err) {
		return nil, err
	}
	if err == nil {
		if err = json.Unmarshal(data, &s.operations); err != nil {
			return nil, fmt.Errorf("historial de software inválido: %w", err)
		}
		changed := false
		for i := range s.operations {
			if s.operations[i].State == "running" || s.operations[i].State == "cancelling" || s.operations[i].State == "queued" {
				now := time.Now().UTC()
				s.operations[i].State = "unknown"
				s.operations[i].Cancellable = false
				s.operations[i].Message = "El supervisor se interrumpió. Comprueba el estado del proveedor antes de reintentar."
				s.operations[i].Finished = &now
				changed = true
			}
		}
		if changed {
			if err = s.save(); err != nil {
				return nil, err
			}
		}
	}
	return s, nil
}
func (s *Service) save() error {
	data, err := json.MarshalIndent(s.operations, "", "  ")
	if err != nil {
		return err
	}
	tmp := filepath.Join(s.dir, "operations.tmp")
	if err = os.WriteFile(tmp, data, 0600); err != nil {
		return err
	}
	return os.Rename(tmp, filepath.Join(s.dir, "operations.json"))
}
func (s *Service) Operations() []Operation {
	s.mu.Lock()
	defer s.mu.Unlock()
	return append([]Operation{}, s.operations...)
}
func (s *Service) Snapshot(ctx context.Context) Snapshot {
	_, err := exec.LookPath("flatpak")
	atomic := AtomicStatus{}
	if _, e := exec.LookPath("rpm-ostree"); e == nil {
		atomic.Available = true
		data, e := s.run(ctx, "rpm-ostree", "status", "--json")
		if e != nil {
			atomic.Error = e.Error()
		} else {
			var status struct {
				Deployments []struct {
					Booted  bool   `json:"booted"`
					Staged  bool   `json:"staged"`
					Version string `json:"version"`
				} `json:"deployments"`
			}
			if e = json.Unmarshal(data, &status); e != nil {
				atomic.Error = e.Error()
			} else {
				for _, d := range status.Deployments {
					if d.Booted {
						atomic.Booted = d.Version
					}
					if d.Staged {
						atomic.Staged = true
					}
				}
			}
		}
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	ops := append([]Operation{}, s.operations...)
	return Snapshot{Flatpak: err == nil, Atomic: atomic, Operations: ops}
}
func parsePackages(data []byte) []Package {
	result := []Package{}
	for _, line := range strings.Split(strings.TrimSpace(string(data)), "\n") {
		fields := strings.Split(strings.TrimSuffix(line, "\r"), "\t")
		if len(fields) < 1 || !appID.MatchString(fields[0]) {
			continue
		}
		p := Package{ID: fields[0]}
		if len(fields) > 1 {
			p.Name = fields[1]
		}
		if len(fields) > 2 {
			p.Version = fields[2]
		}
		if len(fields) > 3 {
			p.Remote = fields[3]
		}
		if len(fields) > 4 {
			p.Installation = fields[4]
		}
		if p.Name == "" {
			p.Name = p.ID
		}
		result = append(result, p)
	}
	return result
}

// Catalog queries the user's Flatpak installation and its configured remotes.
// Catalog shares identical requests and keeps short-lived successful results.
// Returned slices are private because callers may attach icon metadata.
func (s *Service) Catalog(ctx context.Context, mode, query string) ([]Package, error) {
	query = strings.TrimSpace(query)
	ttl := time.Duration(0)
	switch mode {
	case "search", "shelf":
		ttl = 2 * time.Minute
	case "installed", "updates-cached":
		ttl = 10 * time.Second
	}
	if ttl == 0 {
		return s.catalog(ctx, mode, query)
	}
	key := mode + "\x00" + query
	s.catalogMu.Lock()
	if s.catalogCache == nil {
		s.catalogCache = make(map[string]catalogEntry)
		s.catalogFlights = make(map[string]*catalogFlight)
	}
	if s.catalogSlots == nil {
		s.catalogSlots = make(chan struct{}, 2)
	}
	if entry, ok := s.catalogCache[key]; ok && time.Now().Before(entry.expires) {
		items := append([]Package(nil), entry.items...)
		s.catalogMu.Unlock()
		return items, nil
	}
	if flight, ok := s.catalogFlights[key]; ok {
		s.catalogMu.Unlock()
		select {
		case <-ctx.Done():
			return nil, ctx.Err()
		case <-flight.done:
			return append([]Package(nil), flight.items...), flight.err
		}
	}
	flight := &catalogFlight{done: make(chan struct{})}
	s.catalogFlights[key] = flight
	generation := s.catalogGeneration
	slots := s.catalogSlots
	s.catalogMu.Unlock()

	var items []Package
	var err error
	select {
	case slots <- struct{}{}:
		items, err = s.catalog(ctx, mode, query)
		<-slots
	case <-ctx.Done():
		err = ctx.Err()
	}
	s.catalogMu.Lock()
	flight.items, flight.err = append([]Package(nil), items...), err
	if s.catalogGeneration == generation {
		delete(s.catalogFlights, key)
		if err == nil {
			if len(s.catalogCache) >= 128 {
				now := time.Now()
				for k, v := range s.catalogCache {
					if !now.Before(v.expires) {
						delete(s.catalogCache, k)
					}
				}
				if len(s.catalogCache) >= 128 {
					for k := range s.catalogCache {
						delete(s.catalogCache, k)
						break
					}
				}
			}
			s.catalogCache[key] = catalogEntry{append([]Package(nil), items...), time.Now().Add(ttl)}
		}
	}
	close(flight.done)
	s.catalogMu.Unlock()
	return items, err
}

func (s *Service) invalidateCatalog() {
	s.catalogMu.Lock()
	s.catalogGeneration++
	s.catalogCache = make(map[string]catalogEntry)
	s.catalogFlights = make(map[string]*catalogFlight)
	s.catalogMu.Unlock()
	s.shelfMu.Lock()
	s.shelfExpires = time.Time{}
	s.shelfIndex = nil
	s.shelfMu.Unlock()
}

func (s *Service) catalog(ctx context.Context, mode, query string) ([]Package, error) {
	if mode == "shelf" {
		return s.localShelf(ctx, query)
	}
	var args []string
	switch mode {
	case "installed":
		args = []string{"list", "--app", "--columns=application:f,name:f,version:f,origin:f,installation:f"}
	case "updates-cached":
		data, err := s.run(ctx, "flatpak", "list", "--app", "--columns=application:f,name:f,version:f,origin:f,installation:f,active:f,latest:f")
		if err != nil {
			return nil, err
		}
		result := []Package{}
		for _, line := range strings.Split(strings.TrimSpace(string(data)), "\n") {
			fields := strings.Split(strings.TrimSuffix(line, "\r"), "\t")
			if len(fields) < 7 || fields[5] == "" || fields[6] == "" || fields[5] == fields[6] {
				continue
			}
			result = append(result, parsePackages([]byte(strings.Join(fields[:5], "\t")))...)
		}
		return result, nil
	case "updates":
		return s.scopedCatalog(ctx, func(scope string) []string {
			return []string{"remote-ls", "--" + scope, "--updates", "--app", "--columns=application:f,name:f,version:f,origin:f"}
		})
	case "search":
		query = strings.TrimSpace(query)
		if len(query) < 2 || len(query) > 100 || strings.HasPrefix(query, "-") || strings.ContainsAny(query, "\r\n\x00") {
			return nil, errors.New("búsqueda inválida")
		}
		items, err := s.scopedCatalog(ctx, func(scope string) []string {
			return []string{"search", "--" + scope, "--columns=application:f,name:f,version:f,remotes:f", query}
		})
		for i := range items {
			items[i].Remote = strings.TrimSpace(strings.Split(items[i].Remote, ",")[0])
		}
		// The same remote can exist in both installations. Prefer the user
		// installation for new installs, which does not require system policy
		// authorization. Keep distinct remotes and installed scopes intact.
		unique := make([]Package, 0, len(items))
		positions := make(map[string]int)
		for _, item := range items {
			key := item.ID + "\x00" + item.Remote
			if i, ok := positions[key]; ok {
				if item.Installation == "user" {
					unique[i] = item
				}
				continue
			}
			positions[key] = len(unique)
			unique = append(unique, item)
		}
		return unique, err
	default:
		return nil, errors.New("consulta desconocida")
	}
	data, err := s.run(ctx, "flatpak", args...)
	if err != nil {
		return nil, err
	}
	return parsePackages(data), nil
}

// Consultar ambos alcances en paralelo permite devolver resultados parciales
// aunque un remoto requiera autorización o tarde en responder.
func (s *Service) scopedCatalog(ctx context.Context, command func(string) []string) ([]Package, error) {
	type response struct {
		items []Package
		err   error
	}
	scopes := []string{"system", "user"}
	responses := make([]response, len(scopes))
	var wg sync.WaitGroup
	for i, scope := range scopes {
		wg.Add(1)
		go func(i int, scope string) {
			defer wg.Done()
			ctx, cancel := context.WithTimeout(ctx, 25*time.Second)
			defer cancel()
			data, err := s.run(ctx, "flatpak", command(scope)...)
			responses[i] = response{items: parsePackages(data), err: err}
		}(i, scope)
	}
	wg.Wait()
	var items []Package
	var failures []string
	for i, result := range responses {
		if result.err != nil {
			failures = append(failures, scopes[i]+": "+result.err.Error())
			continue
		}
		for _, item := range result.items {
			item.Installation = scopes[i]
			items = append(items, item)
		}
	}
	if len(failures) > 0 {
		return items, fmt.Errorf("consulta Flatpak: %s", strings.Join(failures, "; "))
	}
	return items, nil
}

// Start records intent before queueing a provider. Mutations run sequentially.
func (s *Service) Start(kind, id, remote, scope string) (Operation, error) {
	var commandName string
	var args []string
	switch kind {
	case "install", "update", "uninstall":
		if !appID.MatchString(id) || (scope != "user" && scope != "system") {
			return Operation{}, errors.New("aplicación o instalación inválida")
		}
		if kind == "install" {
			if !remoteID.MatchString(remote) {
				return Operation{}, errors.New("remoto inválido")
			}
			args = []string{"install", "--" + scope, "--noninteractive", remote, id}
		} else {
			args = []string{kind, "--" + scope, "--noninteractive", id}
		}
		commandName = "flatpak"
	case "add-flathub":
		if id != "" || remote != "" || scope != "" {
			return Operation{}, errors.New("parámetros inválidos")
		}
		commandName = "flatpak"
		args = []string{"remote-add", "--user", "--if-not-exists", "flathub", "https://dl.flathub.org/repo/flathub.flatpakrepo"}
	case "atomic-upgrade":
		if id != "" || remote != "" || scope != "" {
			return Operation{}, errors.New("parámetros inválidos")
		}
		commandName = "rpm-ostree"
		args = []string{"upgrade"}
	default:
		return Operation{}, errors.New("operación desconocida")
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if len(s.queue) >= 32 {
		return Operation{}, errors.New("la cola está llena")
	}
	// Avoid enqueuing the same request twice while it is pending.
	for _, op := range s.operations {
		if op.Kind == kind && op.AppID == id && (op.State == "running" || op.State == "queued" || op.State == "cancelling") {
			return Operation{}, errors.New("esta operación ya está en curso o en la cola")
		}
	}
	token := make([]byte, 16)
	if _, err := rand.Read(token); err != nil {
		return Operation{}, err
	}
	state := "running"
	if s.active {
		state = "queued"
	}
	op := Operation{ID: hex.EncodeToString(token), Kind: kind, AppID: id, State: state,
		Cancellable: state == "queued" || kind != "atomic-upgrade", Started: time.Now().UTC()}
	old := append([]Operation{}, s.operations...)
	s.operations = append(s.operations, op)
	// Retain pending entries when trimming old history.
	if len(s.operations) > 1000 {
		for i, previous := range s.operations {
			if previous.State != "queued" && previous.State != "running" && previous.State != "cancelling" {
				s.operations = append(s.operations[:i], s.operations[i+1:]...)
				break
			}
		}
	}
	if err := s.save(); err != nil {
		s.operations = old
		return Operation{}, err
	}
	job := queuedJob{op: op, command: commandName, args: args}
	if s.active {
		s.queue = append(s.queue, job)
	} else {
		s.runJobLocked(job)
	}
	return op, nil
}

// runJobLocked starts exactly one provider. The caller holds s.mu.
func (s *Service) runJobLocked(job queuedJob) {
	s.active = true
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Hour)
	s.cancel, s.activeID = cancel, job.op.ID
	go func() {
		defer cancel()
		_, err := s.run(ctx, job.command, job.args...)
		// A failed or interrupted transaction may also have changed provider state.
		s.invalidateCatalog()
		s.mu.Lock()
		defer s.mu.Unlock()
		for i := range s.operations {
			op := &s.operations[i]
			if op.ID != job.op.ID {
				continue
			}
			now := time.Now().UTC()
			op.Finished = &now
			op.State, op.Cancellable = "succeeded", false
			if ctx.Err() != nil {
				op.State = "unknown"
				op.Message = "La operación se interrumpió. Comprueba el estado del proveedor antes de reintentar."
			} else if err != nil {
				op.State, op.Message = "failed", err.Error()
			} else if op.Kind == "atomic-upgrade" {
				op.Message = "Consulta el estado de Atomic para comprobar si hay un reinicio pendiente."
			}
		}
		s.active, s.cancel, s.activeID = false, nil, ""
		if err := s.save(); err != nil {
			fmt.Fprintf(os.Stderr, "software: guardar resultado: %v\n", err)
			s.stopQueueLocked()
			return
		}
		if len(s.queue) == 0 {
			return
		}
		next := s.queue[0]
		s.queue = s.queue[1:]
		for i := range s.operations {
			if s.operations[i].ID == next.op.ID {
				s.operations[i].State = "running"
				s.operations[i].Cancellable = next.op.Kind != "atomic-upgrade"
			}
		}
		if err := s.save(); err != nil {
			fmt.Fprintf(os.Stderr, "software: guardar inicio de cola: %v\n", err)
			s.stopQueueLocked()
			return
		}
		s.runJobLocked(next)
	}()
}

// Stop pending work if its state cannot be persisted. No provider is started
// until the corresponding running state has been saved.
func (s *Service) stopQueueLocked() {
	now := time.Now().UTC()
	for i := range s.operations {
		op := &s.operations[i]
		if op.State == "queued" || op.State == "running" {
			op.State, op.Cancellable, op.Finished = "unknown", false, &now
			op.Message = "La cola se detuvo al guardar su estado. Vuelve a solicitar la operación."
		}
	}
	s.queue = nil
	_ = s.save()
}

// Cancel removes a queued job or interrupts an active provider. An interrupted
// provider must be reconciled because it may already have committed changes.
func (s *Service) Cancel(id string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	for i := range s.operations {
		op := &s.operations[i]
		if op.ID != id {
			continue
		}
		if op.State == "queued" {
			old := *op
			now := time.Now().UTC()
			op.State, op.Cancellable, op.Finished = "cancelled", false, &now
			if err := s.save(); err != nil {
				*op = old
				return err
			}
			for j, job := range s.queue {
				if job.op.ID == id {
					s.queue = append(s.queue[:j], s.queue[j+1:]...)
					break
				}
			}
			return nil
		}
		if !s.active || s.activeID != id || s.cancel == nil || !op.Cancellable || op.State != "running" {
			return errors.New("esta operación no se puede cancelar")
		}
		op.State, op.Cancellable = "cancelling", false
		if err := s.save(); err != nil {
			op.State, op.Cancellable = "running", true
			return err
		}
		s.cancel()
		return nil
	}
	return errors.New("operación desconocida")
}

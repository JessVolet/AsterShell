package diagnostics

import (
	"os"
	"path/filepath"
	"testing"
)

func TestTailAndDirectory(t *testing.T) {
	t.Setenv("XDG_STATE_HOME", t.TempDir())
	dir, err := Directory()
	if err != nil {
		t.Fatal(err)
	}
	if err = os.MkdirAll(dir, 0700); err != nil {
		t.Fatal(err)
	}
	for name, data := range map[string]string{"shell-001.log": "uno\ndos\n", "shell-002.log": "tres\ncuatro\n", "other.log": "ignorar\n"} {
		if err = os.WriteFile(filepath.Join(dir, name), []byte(data), 0600); err != nil {
			t.Fatal(err)
		}
	}
	got, err := Tail(2)
	if err != nil || got != "tres\ncuatro" {
		t.Fatalf("%q %v", got, err)
	}
	if _, err = Tail(0); err == nil {
		t.Fatal("accepted invalid limit")
	}
}

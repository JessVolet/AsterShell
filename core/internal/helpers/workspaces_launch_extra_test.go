package helpers

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestLaunchWorkspaceAppInvalidIDsDoNotChangeFocus(t *testing.T) {
	dir := t.TempDir()
	log := filepath.Join(dir, "niri-calls")
	niriScript := "#!/bin/sh\nprintf '%s\\n' \"$*\" >> \"$CALLS\"\n"
	if err := os.WriteFile(filepath.Join(dir, "niri"), []byte(niriScript), 0700); err != nil {
		t.Fatal(err)
	}
	gtkScript := "#!/bin/sh\nexit 0\n"
	if err := os.WriteFile(filepath.Join(dir, "gtk-launch"), []byte(gtkScript), 0700); err != nil {
		t.Fatal(err)
	}
	t.Setenv("PATH", dir)
	t.Setenv("CALLS", log)
	t.Setenv("NIRI_SOCKET", "/test/socket")

	invalidIDs := []string{
		"",
		"../bad",
		"org/example/App",
		".hidden.app",
		"-flag",
		"_leading",
		"app with space",
		"app;rm -rf /",
		"app\nnewline",
	}

	for _, id := range invalidIDs {
		t.Run(id, func(t *testing.T) {
			err := launchWorkspaceApp("app", id)
			if err == nil {
				t.Fatalf("expected error for invalid id %q", id)
			}
			if !strings.Contains(err.Error(), "identificador de aplicación inválido") {
				t.Fatalf("unexpected error for %q: %v", id, err)
			}
		})
	}

	if data, err := os.ReadFile(log); err == nil {
		t.Fatalf("niri should not be called for invalid ids, got: %s", data)
	} else if !os.IsNotExist(err) {
		t.Fatal(err)
	}
}

func TestLaunchWorkspaceAppMissingGtkLaunchBeforeFocus(t *testing.T) {
	dir := t.TempDir()
	log := filepath.Join(dir, "niri-calls")
	niriScript := "#!/bin/sh\nprintf '%s\\n' \"$*\" >> \"$CALLS\"\n"
	if err := os.WriteFile(filepath.Join(dir, "niri"), []byte(niriScript), 0700); err != nil {
		t.Fatal(err)
	}
	t.Setenv("PATH", dir)
	t.Setenv("CALLS", log)
	t.Setenv("NIRI_SOCKET", "/test/socket")

	err := launchWorkspaceApp("app", "org.example.App")
	if err == nil {
		t.Fatal("expected error when gtk-launch is missing")
	}
	if !strings.Contains(err.Error(), "falta gtk-launch") {
		t.Fatalf("unexpected error: %v", err)
	}
	if data, readErr := os.ReadFile(log); readErr == nil {
		t.Fatalf("niri should not be called when gtk-launch is missing, got: %s", data)
	} else if !os.IsNotExist(readErr) {
		t.Fatal(readErr)
	}
}

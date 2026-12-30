package helpers

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestDesktopEntryPrecedence(t *testing.T) {
	user, system := t.TempDir(), t.TempDir()
	t.Setenv("XDG_DATA_HOME", user)
	t.Setenv("XDG_DATA_DIRS", system)
	write := func(dir, body string) {
		t.Helper()
		path := filepath.Join(dir, "applications", "org.example.Game.desktop")
		if err := os.MkdirAll(filepath.Dir(path), 0700); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(path, []byte(body), 0600); err != nil {
			t.Fatal(err)
		}
	}
	write(system, "[Desktop Entry]\nExec=game\n")
	if !desktopEntryExists("org.example.Game") {
		t.Fatal("system entry missing")
	}
	write(user, "[Desktop Entry]\nHidden=true\nExec=game\n")
	if desktopEntryExists("org.example.Game") {
		t.Fatal("hidden override ignored")
	}
	write(user, "[Desktop Entry]\nDBusActivatable=true\n")
	if !desktopEntryExists("org.example.Game.desktop") {
		t.Fatal("D-Bus entry missing")
	}
	if desktopEntryExists("../bad") {
		t.Fatal("invalid id accepted")
	}
}

func TestDesktopLaunchDoesNotWaitForApplicationPipes(t *testing.T) {
	bin := t.TempDir()
	t.Setenv("PATH", bin)
	if err := os.WriteFile(filepath.Join(bin, "gtk-launch"), []byte("#!/bin/sh\n/bin/sleep 2 &\nexit 0\n"), 0700); err != nil {
		t.Fatal(err)
	}
	start := time.Now()
	if err := launchDesktopEntry("org.example.Game"); err != nil {
		t.Fatal(err)
	}
	if time.Since(start) > time.Second {
		t.Fatal("launch waited for the application to exit")
	}
}

func TestWorkspaceDesktopLaunchAndRecovery(t *testing.T) {
	bin, data := t.TempDir(), t.TempDir()
	t.Setenv("PATH", bin)
	t.Setenv("XDG_DATA_HOME", data)
	t.Setenv("XDG_DATA_DIRS", data)
	t.Setenv("NIRI_SOCKET", "/test/niri")
	log := filepath.Join(bin, "calls")
	t.Setenv("CALLS", log)
	write := func(path, body string, mode os.FileMode) {
		t.Helper()
		if err := os.WriteFile(path, []byte(body), mode); err != nil {
			t.Fatal(err)
		}
	}
	if err := os.MkdirAll(filepath.Join(data, "applications"), 0700); err != nil {
		t.Fatal(err)
	}
	write(filepath.Join(data, "applications", "org.example.Game.desktop"), "[Desktop Entry]\nExec=game\n", 0600)
	write(filepath.Join(bin, "niri"), "#!/bin/sh\nprintf 'niri %s\\n' \"$*\" >> \"$CALLS\"\nif [ \"$2\" = --json ]; then printf '%s' '[{\"name\":\"apps\",\"is_focused\":true}]'; fi\n", 0700)
	write(filepath.Join(bin, "gtk-launch"), "#!/bin/sh\nprintf 'gtk %s\\n' \"$*\" >> \"$CALLS\"\nexit 1\n", 0700)
	if err := launchWorkspaceApp("app", "org.example.Game"); err == nil {
		t.Fatal("expected launch failure")
	}
	calls, err := os.ReadFile(log)
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(calls), "focus-workspace apps") || !strings.Contains(string(calls), "focus-workspace inicio") {
		t.Fatalf("missing recovery: %s", calls)
	}
	if err := os.Remove(log); err != nil {
		t.Fatal(err)
	}
	write(filepath.Join(bin, "gtk-launch"), "#!/bin/sh\nprintf 'gtk %s\\n' \"$*\" >> \"$CALLS\"\nexit 0\n", 0700)
	if err := launchWorkspaceApp("app", "org.example.Game"); err != nil {
		t.Fatal(err)
	}
	calls, err = os.ReadFile(log)
	if err != nil || strings.Contains(string(calls), "focus-workspace inicio") {
		t.Fatalf("unexpected recovery: %s %v", calls, err)
	}
}

func TestDesktopLaunchWithoutNiri(t *testing.T) {
	bin, data := t.TempDir(), t.TempDir()
	t.Setenv("PATH", bin)
	t.Setenv("XDG_DATA_HOME", data)
	t.Setenv("XDG_DATA_DIRS", data)
	t.Setenv("NIRI_SOCKET", "")
	if err := os.MkdirAll(filepath.Join(data, "applications"), 0700); err != nil {
		t.Fatal(err)
	}
	for path, content := range map[string]string{
		filepath.Join(data, "applications", "org.example.Game.desktop"): "[Desktop Entry]\nExec=game\n",
		filepath.Join(bin, "gtk-launch"):                                "#!/bin/sh\n[ \"$1\" = org.example.Game ]\n",
	} {
		if err := os.WriteFile(path, []byte(content), 0700); err != nil {
			t.Fatal(err)
		}
	}
	if err := desktopCommand([]string{"launch", "org.example.Game"}); err != nil {
		t.Fatal(err)
	}
	for _, id := range []string{"../bad", "org.example.Missing"} {
		if err := desktopCommand([]string{"launch", id}); err == nil {
			t.Fatalf("accepted %q", id)
		}
	}
}

func TestDesktopLaunchWithGioFallback(t *testing.T) {
	bin, data := t.TempDir(), t.TempDir()
	t.Setenv("PATH", bin)
	t.Setenv("XDG_DATA_HOME", data)
	t.Setenv("XDG_DATA_DIRS", data)
	entry := filepath.Join(data, "applications", "org.example.Game.desktop")
	if err := os.MkdirAll(filepath.Dir(entry), 0700); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(entry, []byte("[Desktop Entry]\nExec=game\n"), 0600); err != nil {
		t.Fatal(err)
	}
	// Verify argument boundaries even when the data directory contains spaces.
	script := "#!/bin/sh\n[ \"$1\" = launch ] && [ \"$2\" = \"$EXPECTED_ENTRY\" ] && [ \"$#\" = 2 ]\n"
	t.Setenv("EXPECTED_ENTRY", entry)
	if err := os.WriteFile(filepath.Join(bin, "gio"), []byte(script), 0700); err != nil {
		t.Fatal(err)
	}
	if err := desktopCommand([]string{"launch", "org.example.Game"}); err != nil {
		t.Fatal(err)
	}
}

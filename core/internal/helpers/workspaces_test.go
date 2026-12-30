package helpers

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestWorkspaceNames(t *testing.T) {
	for _, name := range []string{"inicio", "apps", "steam-bp", "juegos"} {
		if !workspaceName(name) {
			t.Errorf("missing %s", name)
		}
	}
	if workspaceName("other") {
		t.Fatal("accepted unknown workspace")
	}
	if err := focusWorkspace("other"); err == nil {
		t.Fatal("accepted unknown workspace")
	}
}

func TestWorkspaceFocusIf(t *testing.T) {
	dir := t.TempDir()
	log := filepath.Join(dir, "calls")
	script := "#!/bin/sh\nprintf '%s\\n' \"$*\" >> \"$CALLS\"\nif [ \"$2\" = --json ]; then printf '%s' '[{\"name\":\"juegos\",\"is_focused\":true}]'; fi\n"
	if err := os.WriteFile(filepath.Join(dir, "niri"), []byte(script), 0700); err != nil {
		t.Fatal(err)
	}
	t.Setenv("PATH", dir+string(os.PathListSeparator)+os.Getenv("PATH"))
	t.Setenv("CALLS", log)
	t.Setenv("NIRI_SOCKET", "/test/socket")
	if err := focusWorkspaceIf("apps", "inicio"); err != nil {
		t.Fatal(err)
	}
	if err := focusWorkspaceIf("juegos", "inicio"); err != nil {
		t.Fatal(err)
	}
	data, err := os.ReadFile(log)
	if err != nil {
		t.Fatal(err)
	}
	if strings.Count(string(data), "focus-workspace inicio") != 1 {
		t.Fatalf("unexpected calls: %s", data)
	}
}

func TestWorkspaceLaunchValidation(t *testing.T) {
	t.Setenv("NIRI_SOCKET", "")
	if err := launchWorkspaceApp("app", "../../bad"); err == nil {
		t.Fatal("accepted invalid desktop id")
	}
	if err := focusWorkspace("inicio"); err == nil {
		t.Fatal("accepted missing Niri socket")
	}
	if err := workspaceCommand([]string{"focus-if", "other", "inicio"}); err == nil {
		t.Fatal("accepted invalid source")
	}
}

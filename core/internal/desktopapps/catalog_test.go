package desktopapps

import (
	"os"
	"path/filepath"
	"testing"
)

func TestListXDGPrecedenceAndFlatpak(t *testing.T) {
	user, system := t.TempDir(), t.TempDir()
	t.Setenv("XDG_DATA_HOME", user)
	t.Setenv("XDG_DATA_DIRS", system)
	t.Setenv("LC_ALL", "es_MX.UTF-8")
	write := func(root, path, data string) {
		t.Helper()
		p := filepath.Join(root, path)
		if err := os.MkdirAll(filepath.Dir(p), 0755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(p, []byte(data), 0644); err != nil {
			t.Fatal(err)
		}
	}
	write(system, "applications/org.example.Hidden.desktop", "[Desktop Entry]\nType=Application\nName=Hidden\nExec=test\n")
	write(user, "applications/org.example.Hidden.desktop", "[Desktop Entry]\nHidden=true\n")
	write(user, "flatpak/exports/share/applications/org.example.Game.desktop", "[Desktop Entry]\nType=Application\nName=Game\nName[es]=Juego\nExec=test\nX-Flatpak=org.example.Game\n")
	write(user, "applications/native.desktop", "[Desktop Entry]\nType=Application\nName=Native\nDBusActivatable=true\n")
	write(user, "applications/no.desktop", "[Desktop Entry]\nType=Application\nName=No\nNoDisplay=true\nExec=test\n")
	apps := List()
	found := map[string]App{}
	for _, app := range apps {
		found[app.ID] = app
	}
	if _, ok := found["org.example.Hidden"]; ok {
		t.Fatal("hidden override was ignored")
	}
	if _, ok := found["no"]; ok {
		t.Fatal("NoDisplay was ignored")
	}
	if found["org.example.Game"].Name != "Juego" || found["org.example.Game"].Scope != "user" || found["org.example.Game"].FlatpakID != "org.example.Game" {
		t.Fatalf("bad Flatpak entry: %+v", found["org.example.Game"])
	}
	if found["native"].Name != "Native" {
		t.Fatal("missing DBus application")
	}
}

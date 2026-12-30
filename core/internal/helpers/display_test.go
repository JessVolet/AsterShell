package helpers

import (
	"os"
	"path/filepath"
	"testing"
)

func TestDisplayTrialValidation(t *testing.T) {
	current := 0
	modes := []displayMode{{Width: 1920, Height: 1080, Refresh: 59940}, {Width: 1280, Height: 720, Refresh: 60000}}
	outputs := map[string]displayOutput{"DP-1": {Modes: modes, Current: &current}}
	old, next, err := displayTrialModes(outputs, "DP-1", "1280x720@60.000")
	if err != nil || modeArgument(old) != "1920x1080@59.940" || next != modes[1] {
		t.Fatalf("%v %v %v", old, next, err)
	}
	if _, _, err := displayTrialModes(outputs, "DP-2", "1280x720@60.000"); err == nil {
		t.Fatal("unknown output accepted")
	}
	if _, _, err := displayTrialModes(outputs, "DP-1", "800x600@60.000"); err == nil {
		t.Fatal("unknown mode accepted")
	}
	outputs["DP-1"] = displayOutput{Modes: modes, Custom: true, Current: &current}
	if _, _, err := displayTrialModes(outputs, "DP-1", "1280x720@60.000"); err == nil {
		t.Fatal("unrecoverable custom mode accepted")
	}
}

func TestBacklightInventory(t *testing.T) {
	root := t.TempDir()
	for name, files := range map[string]map[string]string{
		"panel":   {"brightness": "45\n", "max_brightness": "100\n"},
		"invalid": {"brightness": "12", "max_brightness": "0"},
	} {
		dir := filepath.Join(root, name)
		if err := os.Mkdir(dir, 0700); err != nil {
			t.Fatal(err)
		}
		for file, content := range files {
			if err := os.WriteFile(filepath.Join(dir, file), []byte(content), 0600); err != nil {
				t.Fatal(err)
			}
		}
	}
	devices, err := readBacklights(root)
	if err != nil || len(devices) != 1 || devices[0].Name != "panel" || devices[0].Current != 45 || devices[0].Maximum != 100 {
		t.Fatalf("%v %v", devices, err)
	}
}

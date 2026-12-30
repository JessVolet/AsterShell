package helpers

import (
	"encoding/json"
	"flag"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
)

func palette(args []string) error {
	f := flag.NewFlagSet("palette", flag.ContinueOnError)
	color := f.String("color", "#1745ff", "")
	image := f.String("image", "", "")
	mode := f.String("mode", "light", "")
	dest := f.String("output", "", "")
	config := f.String("config", "", "")
	if err := f.Parse(args); err != nil {
		return err
	}
	if (*mode != "light" && *mode != "dark") || *dest == "" {
		return fmt.Errorf("modo o destino inválido")
	}
	root := os.Getenv("VSHELL_SHELL_DIR")
	if root == "" {
		root = filepath.Join(os.Getenv("VSHELL_SOURCE_ROOT"), "quickshell")
	}
	if *config == "" {
		*config = filepath.Join(root, "theme", "matugen.toml")
	}
	cmd := []string{"--config", *config, "--dry-run", "--json", "hex", "--mode", *mode, "--type", "scheme-vibrant"}
	if *image != "" {
		cmd = append(cmd, "image", *image)
	} else {
		cmd = append(cmd, "color", "hex", *color)
	}
	data, err := exec.Command("matugen", cmd...).Output()
	if err != nil {
		return fmt.Errorf("matugen: %w", err)
	}
	roles, err := decodePalette(data)
	if err != nil {
		return err
	}

	data, err = json.MarshalIndent(map[string]any{"mode": *mode, "colors": roles}, "", "  ")
	if err != nil {
		return err
	}
	if err = os.MkdirAll(filepath.Dir(*dest), 0700); err != nil {
		return err
	}
	tmp, err := os.CreateTemp(filepath.Dir(*dest), ".palette-*")
	if err != nil {
		return err
	}
	defer os.Remove(tmp.Name())
	if _, err = tmp.Write(append(data, '\n')); err != nil {
		tmp.Close()
		return err
	}
	if err = tmp.Close(); err != nil {
		return err
	}
	return os.Rename(tmp.Name(), *dest)
}

// Matugen versions emit either a default hex string or a color object.
func decodePalette(data []byte) (map[string]string, error) {
	var result struct {
		Colors map[string]struct {
			Default json.RawMessage `json:"default"`
		} `json:"colors"`
	}
	if err := json.Unmarshal(data, &result); err != nil {
		return nil, err
	}
	roles := make(map[string]string, len(result.Colors))
	for name, value := range result.Colors {
		var color string
		if err := json.Unmarshal(value.Default, &color); err != nil {
			var object struct {
				Color string `json:"color"`
			}
			if err := json.Unmarshal(value.Default, &object); err != nil {
				return nil, fmt.Errorf("color %s: %w", name, err)
			}
			color = object.Color
		}
		if color == "" {
			return nil, fmt.Errorf("color %s vacío", name)
		}
		roles[name] = color
	}
	if roles["primary"] == "" || roles["surface"] == "" {
		return nil, fmt.Errorf("paleta incompleta")
	}
	return roles, nil
}

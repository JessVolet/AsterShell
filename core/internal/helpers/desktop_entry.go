package helpers

import (
	"bufio"
	"context"
	"fmt"
	"io"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"
)

// Desktop IDs are resolved using XDG precedence, including Flatpak exports.
func desktopEntryPath(id string) string {
	if !desktopID.MatchString(id) {
		return ""
	}
	name := strings.TrimSuffix(id, ".desktop") + ".desktop"
	home := os.Getenv("XDG_DATA_HOME")
	if home == "" {
		user, err := os.UserHomeDir()
		if err != nil {
			return ""
		}
		home = filepath.Join(user, ".local", "share")
	}
	dirs := []string{home}
	system := os.Getenv("XDG_DATA_DIRS")
	if system == "" {
		system = "/usr/local/share:/usr/share"
	}
	dirs = append(dirs, strings.Split(system, ":")...)
	dirs = append(dirs, filepath.Join(home, "flatpak", "exports", "share"), "/var/lib/flatpak/exports/share")
	for _, dir := range dirs {
		if !filepath.IsAbs(dir) {
			continue
		}
		root := filepath.Join(dir, "applications")
		var match string
		_ = filepath.WalkDir(root, func(path string, d fs.DirEntry, err error) error {
			if err != nil || d.IsDir() {
				return nil
			}
			rel, e := filepath.Rel(root, path)
			if e == nil && strings.ReplaceAll(rel, string(filepath.Separator), "-") == name {
				match = path
				return fs.SkipAll
			}
			return nil
		})
		if match != "" {
			f, err := os.Open(match)
			if err != nil {
				return ""
			}
			defer f.Close()
			scan := bufio.NewScanner(f)
			section, hidden, valid := false, false, false
			for scan.Scan() {
				line := strings.TrimSpace(scan.Text())
				if strings.HasPrefix(line, "[") {
					section = line == "[Desktop Entry]"
					continue
				}
				if !section {
					continue
				}
				if line == "Hidden=true" {
					hidden = true
				}
				if strings.HasPrefix(line, "Exec=") && len(line) > 5 || line == "DBusActivatable=true" {
					valid = true
				}
			}
			if scan.Err() == nil && !hidden && valid {
				return match
			}
			return ""
		}
	}
	return ""
}

func desktopEntryExists(id string) bool { return desktopEntryPath(id) != "" }

func desktopLauncherAvailable() error {
	for _, name := range []string{"gtk-launch", "gio"} {
		if _, err := exec.LookPath(name); err == nil {
			return nil
		}
	}
	return fmt.Errorf("falta gtk-launch o gio para abrir aplicaciones")
}

// The desktop launcher reports acceptance, not window visibility.
func launchDesktopEntry(id string) error {
	var command string
	var args []string
	if _, err := exec.LookPath("gtk-launch"); err == nil {
		command, args = "gtk-launch", []string{id}
	} else if _, err := exec.LookPath("gio"); err == nil {
		path := desktopEntryPath(id)
		if path == "" {
			return fmt.Errorf("aplicación de escritorio no encontrada: %s", id)
		}
		command, args = "gio", []string{"launch", path}
	} else {
		return desktopLauncherAvailable()
	}
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	// La aplicación puede heredar stderr. Un archivo anónimo evita esperar
	// EOF de una tubería que la aplicación mantenga abierta.
	stderr, err := os.CreateTemp("", "vshell-launch-*")
	if err != nil {
		return fmt.Errorf("preparar lanzamiento: %w", err)
	}
	defer stderr.Close()
	_ = os.Remove(stderr.Name())
	cmd := exec.CommandContext(ctx, command, args...)
	cmd.Stderr = stderr
	err = cmd.Run()
	if err != nil {
		_, _ = stderr.Seek(0, io.SeekStart)
		out, _ := io.ReadAll(io.LimitReader(stderr, 1000))
		return fmt.Errorf("%s: %w: %s", command, err, strings.TrimSpace(string(out)))
	}
	return nil
}

func desktopCommand(args []string) error {
	if len(args) != 2 || args[0] != "launch" || !desktopID.MatchString(args[1]) {
		return fmt.Errorf("uso: desktop launch <desktop-id>")
	}
	if err := desktopLauncherAvailable(); err != nil {
		return err
	}
	if !desktopEntryExists(args[1]) {
		return fmt.Errorf("aplicación de escritorio no encontrada: %s", args[1])
	}
	return launchDesktopEntry(args[1])
}

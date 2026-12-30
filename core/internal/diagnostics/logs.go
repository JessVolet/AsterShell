// Package diagnostics keeps bounded, local copies of native shell stderr.
package diagnostics

import (
	"bufio"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"

	"golang.org/x/sys/unix"
)

const maxSize = 2 << 20
const retained = 12

func Directory() (string, error) {
	base := os.Getenv("XDG_STATE_HOME")
	if base == "" {
		home, err := os.UserHomeDir()
		if err != nil {
			return "", err
		}
		base = filepath.Join(home, ".local", "state")
	}
	if !filepath.IsAbs(base) {
		return "", fmt.Errorf("XDG_STATE_HOME debe ser absoluto")
	}
	return filepath.Join(base, "vshell", "logs"), nil
}

func files(dir string) []string {
	entries, _ := os.ReadDir(dir)
	var result []string
	for _, e := range entries {
		if e.Type().IsRegular() && strings.HasPrefix(e.Name(), "shell-") && strings.HasSuffix(e.Name(), ".log") {
			result = append(result, filepath.Join(dir, e.Name()))
		}
	}
	sort.Strings(result)
	return result
}

// CaptureShellOutput redirects native diagnostics to a private file. Qt can
// write QML messages to stdout. Never enable stdout capture for IPC commands.
func CaptureShellOutput(stdout bool) error {
	dir, err := Directory()
	if err != nil {
		return err
	}
	if err = os.MkdirAll(dir, 0700); err != nil {
		return err
	}
	name := filepath.Join(dir, fmt.Sprintf("shell-%s-%d.log", time.Now().UTC().Format("20060102T150405.000000000Z"), os.Getpid()))
	file, err := os.OpenFile(name, os.O_WRONLY|os.O_CREATE|os.O_EXCL|os.O_APPEND, 0600)
	if err != nil {
		return err
	}
	// Write directly to the file so an abort cannot strand the last messages in a pipe.
	if err = unix.Dup3(int(file.Fd()), 2, 0); err != nil {
		file.Close()
		return err
	}
	if stdout {
		if err = unix.Dup3(int(file.Fd()), 1, 0); err != nil {
			file.Close()
			return err
		}
	}
	file.Close()
	go func() {
		ticker := time.NewTicker(10 * time.Second)
		defer ticker.Stop()
		for range ticker.C {
			var stat unix.Stat_t
			if unix.Fstat(2, &stat) == nil && stat.Size > maxSize {
				_ = unix.Ftruncate(2, 0)
			}
		}
	}()

	existing := files(dir)
	for len(existing) > retained {
		_ = os.Remove(existing[0])
		existing = existing[1:]
	}
	return nil
}

// Tail returns at most limit lines from recent shell logs, oldest first.
func Tail(limit int) (string, error) {
	if limit < 1 || limit > 2000 {
		return "", fmt.Errorf("lines debe estar entre 1 y 2000")
	}
	dir, err := Directory()
	if err != nil {
		return "", err
	}
	var lines []string
	for _, path := range files(dir) {
		f, err := os.Open(path)
		if err != nil {
			continue
		}
		scan := bufio.NewScanner(f)
		scan.Buffer(make([]byte, 4096), maxSize+8192)
		for scan.Scan() {
			lines = append(lines, scan.Text())
			if len(lines) > limit {
				lines = lines[1:]
			}
		}
		f.Close()
	}
	return strings.Join(lines, "\n"), nil
}

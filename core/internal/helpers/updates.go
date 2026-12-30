package helpers

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"syscall"
	"time"

	"golang.org/x/sys/unix"
)

var shaPattern = regexp.MustCompile("^[0-9a-f]{40}$")
var tagPattern = regexp.MustCompile("^v?[0-9]+[.][0-9]+[.][0-9]+$")
var repoPattern = regexp.MustCompile("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$")

func command(timeout time.Duration, dir, name string, args ...string) (string, error) {
	ctx, cancel := context.WithTimeout(context.Background(), timeout)
	defer cancel()
	cmd := exec.CommandContext(ctx, name, args...)
	cmd.Dir = dir
	cmd.Env = append(os.Environ(), "GOTOOLCHAIN=go1.27.3")
	data, err := cmd.CombinedOutput()
	if err != nil {
		msg := strings.TrimSpace(string(data))
		if len(msg) > 1200 {
			msg = msg[len(msg)-1200:]
		}
		return "", fmt.Errorf("%s: %w %s", name, err, msg)
	}
	return strings.TrimSpace(string(data)), nil
}
func git(root string, args ...string) (string, error) {
	if root == "" {
		return "", fmt.Errorf("se requiere una copia Git del proyecto")
	}
	return command(120*time.Second, root, "git", append([]string{"-c", "core.hooksPath=/dev/null"}, args...)...)
}
func updateRoot() string { return os.Getenv("VSHELL_SOURCE_ROOT") }
func inspect(root string) (string, error) {
	top, err := git(root, "rev-parse", "--show-toplevel")
	if err != nil {
		return "", err
	}
	a, _ := filepath.EvalSymlinks(top)
	b, _ := filepath.EvalSymlinks(root)
	if a != b {
		return "", fmt.Errorf("V-Shell debe estar en una copia Git independiente")
	}
	branch, err := git(root, "symbolic-ref", "--short", "HEAD")
	if err != nil || branch != "main" {
		return "", fmt.Errorf("la actualización requiere la rama main")
	}
	status, err := git(root, "status", "--porcelain", "--untracked-files=normal")
	if err != nil {
		return "", err
	}
	if status != "" {
		return "", fmt.Errorf("hay cambios locales. Guárdalos en Git antes de actualizar")
	}
	head, err := git(root, "rev-parse", "HEAD")
	if err != nil || !shaPattern.MatchString(head) {
		return "", fmt.Errorf("no se pudo identificar el commit local")
	}
	return head, nil
}
func github(endpoint string, out any) error {
	req, err := http.NewRequest("GET", "https://api.github.com/"+endpoint, nil)
	if err != nil {
		return err
	}
	req.Header.Set("Accept", "application/vnd.github+json")
	req.Header.Set("User-Agent", "V-Shell-update-checker")
	client := http.Client{Timeout: 12 * time.Second}
	resp, err := client.Do(req)
	if err != nil {
		return fmt.Errorf("no se pudo consultar GitHub")
	}
	defer resp.Body.Close()
	if resp.StatusCode != 200 {
		return fmt.Errorf("GitHub respondió con el código %d", resp.StatusCode)
	}
	return json.NewDecoder(resp.Body).Decode(out)
}
func checkUpdate(args []string) error {
	result, err := check(args)
	if err != nil {
		return output(map[string]string{"error": err.Error()})
	}
	return output(result)
}
func check(args []string) (any, error) {
	if len(args) < 1 || !repoPattern.MatchString(args[0]) {
		return nil, fmt.Errorf("repositorio inválido")
	}
	base := "repos/" + args[0]
	if len(args) < 2 || args[1] != "--commits" {
		var release struct {
			Tag string `json:"tag_name"`
		}
		if err := github(base+"/releases/latest", &release); err != nil {
			return nil, err
		}
		return map[string]string{"tag": release.Tag}, nil
	}
	root := updateRoot()
	top, err := git(root, "rev-parse", "--show-toplevel")
	if err != nil || filepath.Clean(top) != filepath.Clean(root) {
		return nil, fmt.Errorf("no se pudo leer el commit local de Git")
	}
	local, err := git(root, "rev-parse", "HEAD")
	if err != nil || !shaPattern.MatchString(local) {
		return nil, fmt.Errorf("commit local inválido")
	}
	var remote struct {
		SHA string `json:"sha"`
	}
	if err = github(base+"/commits/main", &remote); err != nil {
		return nil, err
	}
	if !shaPattern.MatchString(remote.SHA) {
		return nil, fmt.Errorf("GitHub devolvió un commit inválido")
	}
	if local == remote.SHA {
		return map[string]any{"status": "identical", "remote": remote.SHA, "count": 0}, nil
	}
	var comparison struct {
		Status string `json:"status"`
		Ahead  int    `json:"ahead_by"`
	}
	if err = github(base+"/compare/"+local+"..."+remote.SHA, &comparison); err != nil {
		return nil, err
	}
	return map[string]any{"status": comparison.Status, "remote": remote.SHA, "count": comparison.Ahead}, nil
}

type updateState struct {
	Previous  string `json:"previous"`
	Installed string `json:"installed"`
}

func stateFile(root string) (string, error) {
	p, err := git(root, "rev-parse", "--git-path", "vshell-update.json")
	if err != nil {
		return "", err
	}
	if !filepath.IsAbs(p) {
		p = filepath.Join(root, p)
	}
	return p, nil
}
func readState(path string) updateState {
	var s updateState
	data, _ := os.ReadFile(path)
	_ = json.Unmarshal(data, &s)
	if !shaPattern.MatchString(s.Previous) || !shaPattern.MatchString(s.Installed) {
		return updateState{}
	}
	return s
}
func writeState(path string, s updateState) error {
	f, err := os.CreateTemp(filepath.Dir(path), ".vshell-state-*")
	if err != nil {
		return err
	}
	defer os.Remove(f.Name())
	err = json.NewEncoder(f).Encode(s)
	closeErr := f.Close()
	if err != nil {
		return err
	}
	if closeErr != nil {
		return closeErr
	}
	return os.Rename(f.Name(), path)
}
func rebuild(root string) error {
	binary, tags := os.Getenv("VSHELL_UPDATE_BINARY"), os.Getenv("VSHELL_BUILD_TAGS")
	if binary == "" {
		return nil
	}
	if binary != filepath.Join(root, "core/bin/vshell") || (tags != "withshell" && tags != "withshell,withqtruntime") {
		return fmt.Errorf("perfil de compilación no actualizable")
	}
	if _, err := command(10*time.Minute, root, "make", "-C", "core", "sync-shell"); err != nil {
		return err
	}
	tmp, err := os.MkdirTemp(filepath.Dir(binary), ".vshell-build-")
	if err != nil {
		return err
	}
	defer os.RemoveAll(tmp)
	if strings.Contains(tags, "withqtruntime") {
		library := filepath.Join(root, "core/internal/qtruntimeembed/lib")
		backup := filepath.Join(tmp, "runtime-backup")
		hadLibrary := false
		if _, err := os.Stat(library); err == nil {
			if err := copyDirectory(library, backup); err != nil {
				return err
			}
			hadLibrary = true
		}
		restore := func() {
			_ = os.RemoveAll(library)
			if hadLibrary {
				_ = copyDirectory(backup, library)
			}
		}
		// Always build for the current machine and Qt version before embedding.
		if _, err = command(30*time.Minute, root, "make", "-C", "core", "qtruntime"); err != nil {
			restore()
			return err
		}
		revision, readErr := os.ReadFile(filepath.Join(library, ".source-revision"))
		script, scriptErr := os.ReadFile(filepath.Join(root, "dev/build-dux-runtime.sh"))
		if readErr != nil || scriptErr != nil || !strings.Contains(string(script), "revision="+strings.TrimSpace(string(revision))) {
			restore()
			return fmt.Errorf("el runtime Qt no coincide con la revisión solicitada")
		}
		out := filepath.Join(tmp, "vshell")
		if _, err = command(10*time.Minute, filepath.Join(root, "core"), "go", "build", "-tags", tags, "-o", out, "./cmd/vshell"); err != nil {
			restore()
			return err
		}
		if err = os.Rename(out, binary); err != nil {
			restore()
			return err
		}
		return nil
	}
	out := filepath.Join(tmp, "vshell")
	if _, err = command(10*time.Minute, filepath.Join(root, "core"), "go", "build", "-tags", tags, "-o", out, "./cmd/vshell"); err != nil {
		return err
	}
	return os.Rename(out, binary)
}

func copyDirectory(src, dst string) error {
	if err := os.MkdirAll(dst, 0700); err != nil {
		return err
	}
	entries, err := os.ReadDir(src)
	if err != nil {
		return err
	}
	for _, entry := range entries {
		from, to := filepath.Join(src, entry.Name()), filepath.Join(dst, entry.Name())
		if entry.IsDir() {
			if err := copyDirectory(from, to); err != nil {
				return err
			}
			continue
		}
		info, err := entry.Info()
		if err != nil || !info.Mode().IsRegular() {
			return fmt.Errorf("archivo de runtime inválido: %s", from)
		}
		input, err := os.Open(from)
		if err != nil {
			return err
		}
		output, err := os.OpenFile(to, os.O_CREATE|os.O_WRONLY|os.O_TRUNC, info.Mode().Perm())
		if err != nil {
			input.Close()
			return err
		}
		_, copyErr := io.Copy(output, input)
		input.Close()
		closeErr := output.Close()
		if copyErr != nil {
			return copyErr
		}
		if closeErr != nil {
			return closeErr
		}
	}
	return nil
}
func installUpdate(args []string) error {
	result, err := performUpdate(args)
	if err != nil {
		return output(map[string]string{"error": err.Error()})
	}
	return output(result)
}
func performUpdate(args []string) (any, error) {
	return performUpdateFrom(args, updateRoot(), "https://github.com/JessVolet/AsterShell.git", rebuild)
}

func performUpdateFrom(args []string, root, source string, build func(string) error) (any, error) {
	if len(args) == 0 {
		return nil, fmt.Errorf("falta la acción")
	}
	if args[0] == "status" {
		_, err := git(root, "rev-parse", "--show-toplevel")
		if err != nil {
			return map[string]bool{"sourceCheckout": false, "rollback": false}, nil
		}
		p, err := stateFile(root)
		if err != nil {
			return nil, err
		}
		s := readState(p)
		head, err := inspect(root)
		return map[string]bool{"sourceCheckout": true, "rollback": err == nil && s.Installed != "" && head == s.Installed}, nil
	}
	if args[0] != "install" && args[0] != "rollback" {
		return nil, fmt.Errorf("acción inválida")
	}
	p, err := stateFile(root)
	if err != nil {
		return nil, err
	}
	lock, err := os.OpenFile(filepath.Join(filepath.Dir(p), "vshell-update.lock"), os.O_CREATE|os.O_RDWR, 0600)
	if err != nil {
		return nil, err
	}
	defer lock.Close()
	if err = unix.Flock(int(lock.Fd()), syscall.LOCK_EX|syscall.LOCK_NB); err != nil {
		return nil, fmt.Errorf("ya hay otra actualización en curso")
	}
	defer unix.Flock(int(lock.Fd()), syscall.LOCK_UN)
	old, err := inspect(root)
	if err != nil {
		return nil, err
	}
	if args[0] == "rollback" {
		s := readState(p)
		if s.Installed != old {
			return nil, fmt.Errorf("no hay una actualización reversible")
		}
		ref, err := git(root, "rev-parse", "refs/vshell/previous")
		if err != nil || ref != s.Previous {
			return nil, fmt.Errorf("referencia de recuperación inválida")
		}
		if _, err = git(root, "reset", "--keep", s.Previous); err != nil {
			return nil, err
		}
		if err = build(root); err != nil {
			_, _ = git(root, "reset", "--keep", old)
			return nil, err
		}
		_ = os.Remove(p)
		return map[string]any{"message": "Versión anterior restaurada.", "reload": true, "restart": os.Getenv("VSHELL_UPDATE_BINARY") != ""}, nil
	}
	if len(args) != 3 {
		return nil, fmt.Errorf("destino inválido")
	}
	mode, target := args[1], args[2]
	ref := ""
	if mode == "commits" && shaPattern.MatchString(target) {
		ref = "refs/heads/main"
	} else if mode == "releases" && tagPattern.MatchString(target) {
		ref = "refs/tags/" + target
	} else {
		return nil, fmt.Errorf("destino inválido")
	}
	if _, err = git(root, "fetch", "--no-tags", source, ref); err != nil {
		return nil, err
	}
	next, err := git(root, "rev-parse", "FETCH_HEAD^{commit}")
	if err != nil {
		return nil, err
	}
	if mode == "commits" && next != target {
		return nil, fmt.Errorf("main cambió. Busca actualizaciones otra vez")
	}
	if next == old {
		return map[string]string{"message": "La copia local ya está al día."}, nil
	}
	base, err := git(root, "merge-base", old, next)
	if err != nil || base != old {
		return nil, fmt.Errorf("la actualización no es un avance directo")
	}
	head, err := inspect(root)
	if err != nil || head != old {
		return nil, fmt.Errorf("la copia local cambió durante la descarga")
	}
	if _, err = git(root, "update-ref", "refs/vshell/previous", old); err != nil {
		return nil, err
	}
	if _, err = git(root, "merge", "--ff-only", "--no-overwrite-ignore", next); err != nil {
		return nil, err
	}
	if err = build(root); err != nil {
		_, _ = git(root, "reset", "--keep", old)
		return nil, err
	}
	if err = writeState(p, updateState{old, next}); err != nil {
		return nil, err
	}
	return map[string]any{"message": "Actualización aplicada.", "reload": true, "restart": os.Getenv("VSHELL_UPDATE_BINARY") != ""}, nil
}

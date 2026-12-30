package helpers

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"regexp"
	"syscall"
	"time"
)

var desktopID = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9._-]*$`)

func workspaceName(name string) bool {
	switch name {
	case "inicio", "apps", "steam-bp", "juegos":
		return true
	}
	return false
}

type niriWorkspace struct {
	Name    string `json:"name"`
	Focused bool   `json:"is_focused"`
}

func workspaceNiri(args ...string) ([]byte, error) {
	if os.Getenv("NIRI_SOCKET") == "" {
		return nil, fmt.Errorf("Niri no está disponible en esta sesión")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 4*time.Second)
	defer cancel()
	out, err := exec.CommandContext(ctx, "niri", args...).CombinedOutput()
	if err != nil {
		return nil, fmt.Errorf("Niri: %w: %s", err, out)
	}
	return out, nil
}

func focusWorkspace(name string) error {
	if !workspaceName(name) {
		return fmt.Errorf("espacio de trabajo desconocido: %s", name)
	}
	_, err := workspaceNiri("msg", "action", "focus-workspace", name)
	return err
}

// Only return to the shell if the user is still on the departing workspace.
func focusWorkspaceIf(from, to string) error {
	if !workspaceName(from) || !workspaceName(to) {
		return fmt.Errorf("espacio de trabajo desconocido")
	}
	data, err := workspaceNiri("msg", "--json", "workspaces")
	if err != nil {
		return err
	}
	var workspaces []niriWorkspace
	if err = json.Unmarshal(data, &workspaces); err != nil {
		return err
	}
	for _, workspace := range workspaces {
		if workspace.Focused && workspace.Name == from {
			return focusWorkspace(to)
		}
	}
	return nil
}

// Detached children must not inherit the QML process pipes.
func startWorkspaceApp(command string, args ...string) error {
	cmd := exec.Command(command, args...)
	cmd.SysProcAttr = &syscall.SysProcAttr{Setsid: true}
	if err := cmd.Start(); err != nil {
		return err
	}
	go func() { _ = cmd.Wait() }()
	return nil
}

func launchWorkspaceApp(kind, id string) error {
	var command, space string
	var args []string
	switch kind {
	case "app":
		if !desktopID.MatchString(id) {
			return fmt.Errorf("identificador de aplicación inválido")
		}
		space = "apps"
	case "steam":
		if _, err := exec.LookPath("steam"); err != nil {
			return fmt.Errorf("Steam no está instalado")
		}
		command, space, args = "gamescope", "steam-bp", []string{"-e", "--", "steam", "-gamepadui"}
	default:
		return fmt.Errorf("tipo de lanzamiento desconocido")
	}
	if kind == "app" {
		if err := desktopLauncherAvailable(); err != nil {
			return err
		}
		if !desktopEntryExists(id) {
			return fmt.Errorf("aplicación de escritorio no encontrada: %s", id)
		}
	} else if _, err := exec.LookPath(command); err != nil {
		return fmt.Errorf("falta %s", command)
	}
	if err := focusWorkspace(space); err != nil {
		return err
	}
	var launchErr error
	if kind == "app" {
		launchErr = launchDesktopEntry(id)
	} else {
		launchErr = startWorkspaceApp(command, args...)
	}
	if err := launchErr; err != nil {
		_ = focusWorkspaceIf(space, "inicio")
		return fmt.Errorf("no se pudo iniciar %s: %w", kind, err)
	}
	return nil
}

func workspaceCommand(args []string) error {
	if len(args) == 2 && args[0] == "focus" {
		return focusWorkspace(args[1])
	}
	if len(args) == 3 && args[0] == "focus-if" {
		return focusWorkspaceIf(args[1], args[2])
	}
	if len(args) == 2 && args[0] == "app" {
		return launchWorkspaceApp("app", args[1])
	}
	if len(args) == 1 && args[0] == "steam" {
		return launchWorkspaceApp("steam", "")
	}
	return fmt.Errorf("uso: workspace focus <nombre> | focus-if <origen> <destino> | app <desktop-id> | steam")
}

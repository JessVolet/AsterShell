package helpers

import (
	"bufio"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"os/exec"
	"os/signal"
	"syscall"
	"time"
)

type displayMode struct {
	Width     int  `json:"width"`
	Height    int  `json:"height"`
	Refresh   int  `json:"refresh_rate"`
	Preferred bool `json:"is_preferred"`
}
type displayOutput struct {
	Name    string        `json:"name"`
	Make    string        `json:"make"`
	Model   string        `json:"model"`
	Modes   []displayMode `json:"modes"`
	Current *int          `json:"current_mode"`
	Custom  bool          `json:"is_custom_mode"`
}

type displayRunner func(...string) ([]byte, error)

func niriDisplay(args ...string) ([]byte, error) {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	return exec.CommandContext(ctx, "niri", args...).Output()
}
func readDisplays(run displayRunner) (map[string]displayOutput, error) {
	data, err := run("msg", "--json", "outputs")
	if err != nil {
		return nil, fmt.Errorf("no se pudieron consultar las pantallas de Niri: %w", err)
	}
	var outputs map[string]displayOutput
	if err := json.Unmarshal(data, &outputs); err != nil {
		return nil, err
	}
	return outputs, nil
}
func modeArgument(m displayMode) string {
	return fmt.Sprintf("%dx%d@%d.%03d", m.Width, m.Height, m.Refresh/1000, m.Refresh%1000)
}
func displayTrialModes(outputs map[string]displayOutput, name string, target string) (displayMode, displayMode, error) {
	out, ok := outputs[name]
	if !ok || out.Custom || out.Current == nil || *out.Current < 0 || *out.Current >= len(out.Modes) {
		return displayMode{}, displayMode{}, fmt.Errorf("la pantalla no tiene un modo actual recuperable")
	}
	for _, mode := range out.Modes {
		if modeArgument(mode) == target {
			return out.Modes[*out.Current], mode, nil
		}
	}
	return displayMode{}, displayMode{}, fmt.Errorf("modo de pantalla inválido")
}
func setDisplayMode(run displayRunner, name string, mode displayMode) error {
	_, err := run("msg", "output", name, "mode", modeArgument(mode))
	return err
}

// A detached watchdog owns the rollback. Losing the UI or its launcher closes
// the pipe, which causes the watchdog to restore the original mode.
func displayTrial(args []string) error {
	if len(args) != 2 {
		return fmt.Errorf("se requiere salida y modo")
	}
	exe, err := os.Executable()
	if err != nil {
		return err
	}
	cmd := exec.Command(exe, "helper", "display-watch", args[0], args[1])
	cmd.SysProcAttr = &syscall.SysProcAttr{Setsid: true}
	cmd.Stdout, cmd.Stderr = os.Stdout, os.Stderr
	pipe, err := cmd.StdinPipe()
	if err != nil {
		return err
	}
	if err = cmd.Start(); err != nil {
		return err
	}
	go func() { _, _ = io.Copy(pipe, os.Stdin); _ = pipe.Close() }()
	return cmd.Wait()
}
func displayWatch(args []string) error {
	if len(args) != 2 {
		return fmt.Errorf("se requiere salida e índice de modo")
	}
	signal.Ignore(syscall.SIGPIPE)
	outputs, err := readDisplays(niriDisplay)
	if err != nil {
		return err
	}
	old, next, err := displayTrialModes(outputs, args[0], args[1])
	if err != nil {
		return err
	}
	if modeArgument(old) == modeArgument(next) {
		return fmt.Errorf("el modo ya está activo")
	}
	signals := make(chan os.Signal, 1)
	signal.Notify(signals, syscall.SIGTERM, syscall.SIGINT, syscall.SIGHUP)
	defer signal.Stop(signals)
	if err = setDisplayMode(niriDisplay, args[0], next); err != nil {
		_ = setDisplayMode(niriDisplay, args[0], old)
		return fmt.Errorf("no se pudo aplicar el modo: %w", err)
	}
	confirmed := false
	defer func() {
		if !confirmed {
			err := setDisplayMode(niriDisplay, args[0], old)
			result := map[string]any{"state": "reverted"}
			if err != nil {
				result["state"] = "rollback_failed"
				result["error"] = err.Error()
			}
			_ = output(result)
		}
	}()
	_ = output(map[string]any{"state": "trial", "seconds": 15})
	input := make(chan bool, 1)
	go func() {
		scanner := bufio.NewScanner(os.Stdin)
		ok := scanner.Scan() && scanner.Text() == "confirm"
		input <- ok
	}()
	timer := time.NewTimer(15 * time.Second)
	defer timer.Stop()
	select {
	case confirmed = <-input:
	case <-timer.C:
	case <-signals:
	}
	if confirmed {
		_ = output(map[string]any{"state": "confirmed"})
	}
	return nil
}

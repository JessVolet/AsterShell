package main

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"runtime/debug"
	"strings"
	"syscall"

	"github.com/JessVolet/AsterShell/core/internal/backend"
	"github.com/JessVolet/AsterShell/core/internal/qtruntimeembed"
	"github.com/JessVolet/AsterShell/core/internal/shellembed"
	"github.com/duxlabs-dev/dux-go/ipc"
	"github.com/duxlabs-dev/dux-go/qtruntime"
	"github.com/duxlabs-dev/dux-go/shellapp"
	"github.com/spf13/cobra"
	"golang.org/x/sys/unix"
)

var Version = "dev"

const appID = "vshell"

var shellApp = shellapp.New(shellapp.Config{
	ID:        appID,
	EnvPrefix: "VSHELL",
	QSAppID:   "dev.aster.shell",
	Version:   Version,
	Embedded:  embeddedShell{},
	QtRuntime: qtruntimeembed.Extract,
	Boot: func(ctx context.Context) (shellapp.Backend, error) {
		return backend.Start(ctx, appID, Version)
	},
})

type embeddedShell struct{}

func (embeddedShell) Available() bool                    { return shellembed.Available() }
func (embeddedShell) Extract(dir string) (string, error) { return shellembed.Extract(dir) }
func (embeddedShell) Prune(dir, keep string)             { shellembed.Prune(dir, keep) }

func runningSocket() (string, error) {
	if path := os.Getenv("VSHELL_SOCKET"); path != "" {
		return path, nil
	}
	if os.Getenv("WAYLAND_DISPLAY") != "" {
		if path, ok := shellApp.SessionSocketPath(); ok {
			return path, nil
		}
		return "", fmt.Errorf("no V-Shell instance for this Wayland session")
	}
	return ipc.FindRunningSocket(appID)
}

// Signal only the IPC server's supervisor, never its UI child.
func signalSupervisor(signal syscall.Signal) error {
	path, err := runningSocket()
	if err != nil {
		return err
	}
	fd, err := unix.Socket(unix.AF_UNIX, unix.SOCK_STREAM|unix.SOCK_CLOEXEC, 0)
	if err != nil {
		return err
	}
	defer unix.Close(fd)
	if err := unix.Connect(fd, &unix.SockaddrUnix{Name: path}); err != nil {
		return err
	}
	peer, err := unix.GetsockoptUcred(fd, unix.SOL_SOCKET, unix.SO_PEERCRED)
	if err != nil {
		return err
	}
	if peer.Uid != uint32(os.Getuid()) || filepath.Base(path) != fmt.Sprintf("%s-%d.sock", appID, peer.Pid) {
		return fmt.Errorf("unexpected supervisor socket peer")
	}
	pidFile := filepath.Join(filepath.Dir(path), fmt.Sprintf("%s-%d.pid", appID, peer.Pid))
	if _, err := os.Stat(pidFile); err != nil {
		return fmt.Errorf("supervisor PID record: %w", err)
	}
	return syscall.Kill(int(peer.Pid), signal)
}

func parseParams(args []string) (map[string]any, error) {
	if len(args) == 0 {
		return nil, nil
	}
	params := make(map[string]any, len(args))
	for _, arg := range args {
		key, raw, ok := strings.Cut(arg, "=")
		if !ok || key == "" {
			return nil, fmt.Errorf("expected key=value, got %q", arg)
		}
		var value any
		if json.Unmarshal([]byte(raw), &value) != nil {
			value = raw
		}
		params[key] = value
	}
	return params, nil
}

func main() {
	qtruntime.MaybeRunAndExit(qtruntimeembed.Extract)
	// The separate lock process must use the same Qt runtime as the shell.
	executable, err := os.Executable()
	if err != nil {
		fmt.Fprintln(os.Stderr, "resolve V-Shell executable:", err)
		os.Exit(1)
	}
	if err := os.Setenv("VSHELL_EXECUTABLE", executable); err != nil {
		fmt.Fprintln(os.Stderr, "set V-Shell executable:", err)
		os.Exit(1)
	}
	// Only a binary built inside its own source checkout may rebuild itself.
	// Installed binaries never write into the installation prefix.
	_ = os.Unsetenv("VSHELL_SOURCE_ROOT")
	_ = os.Unsetenv("VSHELL_UPDATE_BINARY")
	_ = os.Unsetenv("VSHELL_BUILD_TAGS")
	sourceRoot := filepath.Dir(filepath.Dir(filepath.Dir(executable)))
	if executable == filepath.Join(sourceRoot, "core", "bin", "vshell") {
		if _, err := os.Stat(filepath.Join(sourceRoot, "quickshell", "shell.qml")); err == nil {
			_ = os.Setenv("VSHELL_SOURCE_ROOT", sourceRoot)
			_ = os.Setenv("VSHELL_UPDATE_BINARY", executable)
			if info, ok := debug.ReadBuildInfo(); ok {
				for _, setting := range info.Settings {
					if setting.Key == "-tags" {
						_ = os.Setenv("VSHELL_BUILD_TAGS", setting.Value)
					}
				}
			}
		}
	}
	// Preserve the development launcher and its repository-scoped config path.
	args := os.Args[1:]
	if len(args) >= 2 && args[0] == "--root" {
		root, err := filepath.Abs(args[1])
		if err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
		args = append([]string{"--config", filepath.Join(root, "quickshell")}, args[2:]...)
	}
	root := &cobra.Command{Use: appID, SilenceUsage: true, SilenceErrors: true}
	root.PersistentFlags().StringVarP(shellApp.CustomConfigVar(), "config", "c", "", "QML directory containing shell.qml")
	root.PersistentPreRunE = func(*cobra.Command, []string) error {
		if config := *shellApp.CustomConfigVar(); config != "" {
			absolute, err := filepath.Abs(config)
			if err != nil {
				return err
			}
			return os.Setenv("VSHELL_SHELL_DIR", absolute)
		}
		return nil
	}
	for _, command := range shellApp.Commands() {
		if command.Name() == "restart" {
			command.PreRunE = nil
			command.RunE = func(*cobra.Command, []string) error { return signalSupervisor(syscall.SIGUSR1) }
		}
		if command.Name() == "kill" {
			command.Aliases = append(command.Aliases, "stop")
			command.RunE = func(*cobra.Command, []string) error { return signalSupervisor(syscall.SIGTERM) }
		}
		if command.Name() == "restart-detached" {
			command.PreRunE = shellApp.ResolveConfig
		}
		root.AddCommand(command)
	}
	root.AddCommand(&cobra.Command{Use: "version", Run: func(*cobra.Command, []string) {
		fmt.Println(appID, Version)
	}})
	root.AddCommand(&cobra.Command{Use: "status", RunE: func(*cobra.Command, []string) error {
		path, err := runningSocket()
		if err != nil {
			return err
		}
		fmt.Println("V-Shell activo:", path)
		return nil
	}})
	root.AddCommand(&cobra.Command{
		Use:  "ipc <method> [key=value...]",
		Args: cobra.MinimumNArgs(1),
		RunE: func(_ *cobra.Command, args []string) error {
			// Keep existing Quickshell IPC calls available to development scripts.
			if args[0] == "call" || args[0] == "list" || args[0] == "show" {
				if err := shellApp.ResolveConfig(nil, nil); err != nil {
					return err
				}
				cmd := qtruntime.Command(context.Background(), append([]string{"ipc", "--path", shellApp.ConfigPath()}, args...)...)
				cmd.Stdin, cmd.Stdout, cmd.Stderr = os.Stdin, os.Stdout, os.Stderr
				return cmd.Run()
			}
			params, err := parseParams(args[1:])
			if err != nil {
				return err
			}
			path, err := runningSocket()
			if err != nil {
				return err
			}
			client, err := ipc.Dial(path)
			if err != nil {
				return err
			}
			defer client.Close()
			reply, err := client.Call(ipc.Request{ID: 1, Method: args[0], Params: params})
			if err != nil {
				return err
			}
			if reply.Error != "" {
				return fmt.Errorf("ipc: %s", reply.Error)
			}
			return json.NewEncoder(os.Stdout).Encode(reply.Result)
		},
	})
	root.SetArgs(args)
	if err := root.Execute(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

package helpers

import (
	"bufio"
	"context"
	"encoding/json"
	"flag"
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"syscall"
	"time"

	"github.com/godbus/dbus/v5"
	"golang.org/x/sys/unix"
)

type sleepEvent struct {
	kind     string
	data     map[string]any
	bus      *dbus.Conn
	sleeping bool
}
type sleepService struct {
	socket                                string
	lockerConfig                          string
	events                                chan sleepEvent
	clients                               map[net.Conn]bool
	auto, sleeping, secure, authenticated bool
	bus                                   *dbus.Conn
	inhibitor                             int
	locker                                *exec.Cmd
	config                                map[string]any
	generation                            int
}

func (s *sleepService) emit(data map[string]any) {
	b, _ := json.Marshal(data)
	b = append(b, '\n')
	for c := range s.clients {
		_ = c.SetWriteDeadline(time.Now().Add(200 * time.Millisecond))
		if _, err := c.Write(b); err != nil {
			c.Close()
			delete(s.clients, c)
		}
	}
}
func (s *sleepService) availability() {
	s.emit(map[string]any{"event": "availability", "available": s.bus != nil, "inhibited": s.inhibitor >= 0})
}
func (s *sleepService) closeInhibitor() {
	if s.inhibitor >= 0 {
		unix.Close(s.inhibitor)
		s.inhibitor = -1
	}
}
func (s *sleepService) syncInhibitor() {
	if !s.auto || s.sleeping || s.bus == nil {
		s.closeInhibitor()
		return
	}
	if s.inhibitor >= 0 {
		return
	}
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()
	var fd dbus.UnixFD
	err := s.bus.Object("org.freedesktop.login1", dbus.ObjectPath("/org/freedesktop/login1")).CallWithContext(ctx, "org.freedesktop.login1.Manager.Inhibit", 0, "sleep", "V-Shell", "Bloquear la sesión antes de suspender", "delay").Store(&fd)
	if err != nil {
		s.emit(map[string]any{"event": "error", "message": "logind rechazó el inhibidor: " + err.Error()})
		return
	}
	s.inhibitor = int(fd)
}
func (s *sleepService) launch() {
	if s.locker != nil {
		return
	}
	exe := os.Getenv("VSHELL_EXECUTABLE")
	root := os.Getenv("VSHELL_SHELL_DIR")
	if root == "" {
		root = filepath.Join(os.Getenv("VSHELL_SOURCE_ROOT"), "quickshell")
	}
	if exe == "" {
		s.emit(map[string]any{"event": "error", "message": "Ejecutable de V-Shell no disponible."})
		return
	}
	config, _ := json.Marshal(s.config)
	configPath := s.lockerConfig
	if configPath == "" {
		configPath = filepath.Join(root, "Services", "secure-lock", "shell.qml")
	}
	cmd := exec.Command(exe, "qs", "--path", configPath)
	cmd.Env = append(os.Environ(), "V_SHELL_LOCK_SOCKET="+s.socket, "V_SHELL_LOCK_CONFIG="+string(config))
	cmd.SysProcAttr = &syscall.SysProcAttr{Setsid: true}
	cmd.Stderr = os.Stderr
	if err := cmd.Start(); err != nil {
		s.emit(map[string]any{"event": "error", "message": "No se pudo iniciar el bloqueo: " + err.Error()})
		return
	}
	s.locker = cmd
	s.secure = false
	s.authenticated = false
	go func() { _ = cmd.Wait(); s.events <- sleepEvent{kind: "exit"} }()
}
func watchLogin(events chan<- sleepEvent) {
	for {
		bus, err := dbus.ConnectSystemBus()
		if err == nil {
			sig := make(chan *dbus.Signal, 16)
			bus.Signal(sig)
			err = bus.AddMatchSignal(dbus.WithMatchSender("org.freedesktop.login1"), dbus.WithMatchObjectPath("/org/freedesktop/login1"), dbus.WithMatchInterface("org.freedesktop.login1.Manager"), dbus.WithMatchMember("PrepareForSleep"))
			if err == nil {
				events <- sleepEvent{kind: "bus", bus: bus}
				for signal := range sig {
					if signal != nil && signal.Name == "org.freedesktop.login1.Manager.PrepareForSleep" && len(signal.Body) > 0 {
						sleeping, _ := signal.Body[0].(bool)
						events <- sleepEvent{kind: "sleep", sleeping: sleeping}
					}
				}
				events <- sleepEvent{kind: "bus-down"}
			}
			bus.Close()
		}
		time.Sleep(5 * time.Second)
	}
}
func peerSameUser(c *net.UnixConn) bool {
	raw, err := c.SyscallConn()
	if err != nil {
		return false
	}
	ok := false
	_ = raw.Control(func(fd uintptr) {
		cred, e := unix.GetsockoptUcred(int(fd), unix.SOL_SOCKET, unix.SO_PEERCRED)
		ok = e == nil && cred.Uid == uint32(os.Getuid())
	})
	return ok
}
func sleepLock(args []string) error {
	flags := flag.NewFlagSet("sleep-lock", flag.ContinueOnError)
	path := flags.String("socket", "", "")
	config := flags.String("config", "", "")
	if err := flags.Parse(args); err != nil {
		return err
	}
	if *path == "" || !filepath.IsAbs(*path) {
		return fmt.Errorf("socket absoluto requerido")
	}
	listener, err := net.ListenUnix("unix", &net.UnixAddr{Name: *path, Net: "unix"})
	if err != nil {
		return err
	}
	defer listener.Close()
	defer os.Remove(*path)
	if err = os.Chmod(*path, 0600); err != nil {
		return err
	}
	s := &sleepService{socket: *path, lockerConfig: *config, events: make(chan sleepEvent, 64), clients: map[net.Conn]bool{}, inhibitor: -1}
	defer s.closeInhibitor()
	go watchLogin(s.events)
	go func() {
		for {
			c, err := listener.AcceptUnix()
			if err != nil {
				return
			}
			if !peerSameUser(c) {
				c.Close()
				continue
			}
			s.events <- sleepEvent{kind: "connect", data: map[string]any{"conn": c}}
			go func() {
				scan := bufio.NewScanner(c)
				scan.Buffer(make([]byte, 4096), 16384)
				for scan.Scan() {
					var msg map[string]any
					if json.Unmarshal(scan.Bytes(), &msg) == nil {
						msg["connection"] = c
						s.events <- sleepEvent{kind: "message", data: msg}
					}
				}
				s.events <- sleepEvent{kind: "disconnect", data: map[string]any{"conn": c}}
			}()
		}
	}()
	// The locker may outlive the shell while the session is secured. Keep
	// serving it until authentication finishes, then release the inhibitor.
	scheduleIdle := func(delay time.Duration) {
		time.AfterFunc(delay, func() { s.events <- sleepEvent{kind: "idle"} })
	}
	scheduleIdle(10 * time.Second)
	for event := range s.events {
		switch event.kind {
		case "connect":
			c := event.data["conn"].(net.Conn)
			s.clients[c] = false
			b, _ := json.Marshal(map[string]any{"event": "availability", "available": s.bus != nil, "inhibited": s.inhibitor >= 0})
			_, _ = c.Write(append(b, '\n'))
			sleepState, _ := json.Marshal(map[string]any{"event": "sleeping", "sleeping": s.sleeping})
			_, _ = c.Write(append(sleepState, byte(10)))
		case "disconnect":
			c := event.data["conn"].(net.Conn)
			delete(s.clients, c)
			c.Close()
			scheduleIdle(3 * time.Second)
		case "idle":
			primary := false
			for _, configured := range s.clients {
				if configured {
					primary = true
					break
				}
			}
			if !primary && s.locker == nil {
				return nil
			}
		case "bus":
			s.bus = event.bus
			s.syncInhibitor()
			s.availability()
		case "bus-down":
			s.bus = nil
			s.closeInhibitor()
			s.availability()
		case "sleep":
			s.sleeping = event.sleeping
			s.emit(map[string]any{"event": "sleeping", "sleeping": s.sleeping})
			if !s.auto {
				continue
			}
			if s.sleeping {
				s.generation++
				gen := s.generation
				s.launch()
				go func() {
					time.Sleep(4 * time.Second)
					s.events <- sleepEvent{kind: "timeout", data: map[string]any{"generation": gen}}
				}()
			} else {
				s.generation++
				s.syncInhibitor()
				s.availability()
				if !s.secure {
					s.launch()
				}
			}
		case "timeout":
			if event.data["generation"] == s.generation && s.sleeping {
				if !s.secure {
					s.emit(map[string]any{"event": "error", "message": "Wayland no confirmó el bloqueo antes de suspender."})
				}
				s.closeInhibitor()
			}
		case "exit":
			s.locker = nil
			scheduleIdle(3 * time.Second)
			s.secure = false
			s.syncInhibitor()
			s.availability()
			if s.authenticated {
				s.emit(map[string]any{"event": "unlocked"})
			} else {
				s.emit(map[string]any{"event": "error", "message": "El bloqueo terminó sin autenticar. La sesión puede seguir bloqueada."})
			}
		case "message":
			switch event.data["op"] {
			case "configure":
				if c, ok := event.data["connection"].(net.Conn); ok {
					s.clients[c] = true
				}
				if config, ok := event.data["config"].(map[string]any); ok {
					s.config = config
				}
				s.auto, _ = event.data["auto"].(bool)
				s.syncInhibitor()
				s.availability()
			case "lock":
				s.launch()
			case "secure":
				if s.locker != nil {
					s.secure = true
					s.closeInhibitor()
					s.emit(map[string]any{"event": "locked"})
				}
			case "authenticated":
				if s.locker != nil && s.secure {
					s.authenticated = true
				}
			}
		}
	}
	return fmt.Errorf("servicio de bloqueo terminado")
}

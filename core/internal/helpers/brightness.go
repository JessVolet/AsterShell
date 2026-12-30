package helpers

import (
	"context"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	"github.com/godbus/dbus/v5"
)

type backlightInfo struct {
	Name    string `json:"name"`
	Current int    `json:"current"`
	Maximum int    `json:"maximum"`
}

func readBacklights(root string) ([]backlightInfo, error) {
	entries, err := os.ReadDir(root)
	if os.IsNotExist(err) {
		return []backlightInfo{}, nil
	}
	if err != nil {
		return nil, err
	}
	result := []backlightInfo{}
	for _, entry := range entries {
		read := func(name string) (int, error) {
			data, err := os.ReadFile(filepath.Join(root, entry.Name(), name))
			if err != nil {
				return 0, err
			}
			return strconv.Atoi(strings.TrimSpace(string(data)))
		}
		maximum, err := read("max_brightness")
		if err != nil || maximum <= 0 {
			continue
		}
		current, err := read("brightness")
		if err != nil || current < 0 || current > maximum {
			continue
		}
		result = append(result, backlightInfo{entry.Name(), current, maximum})
	}
	return result, nil
}

func brightnessInfo() error {
	devices, err := readBacklights("/sys/class/backlight")
	if err != nil {
		return err
	}
	return output(devices)
}

func setBrightness(args []string) error {
	if len(args) != 2 {
		return fmt.Errorf("se requiere dispositivo y nivel")
	}
	level, err := strconv.Atoi(args[1])
	if err != nil || level < 0 || level > 100 {
		return fmt.Errorf("porcentaje inválido")
	}
	devices, err := readBacklights("/sys/class/backlight")
	if err != nil {
		return err
	}
	var device *backlightInfo
	for i := range devices {
		if devices[i].Name == args[0] {
			device = &devices[i]
			break
		}
	}
	if device == nil {
		return fmt.Errorf("retroiluminación no disponible")
	}
	conn, err := dbus.SystemBus()
	if err != nil {
		return err
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	manager := conn.Object("org.freedesktop.login1", "/org/freedesktop/login1")
	var sessions []struct {
		ID   string
		UID  uint32
		User string
		Seat string
		Path dbus.ObjectPath
	}
	if err := manager.CallWithContext(ctx, "org.freedesktop.login1.Manager.ListSessions", 0).Store(&sessions); err != nil {
		return err
	}
	for _, session := range sessions {
		if session.UID != uint32(os.Getuid()) || session.Seat == "" {
			continue
		}
		obj := conn.Object("org.freedesktop.login1", session.Path)
		var active dbus.Variant
		if err := obj.CallWithContext(ctx, "org.freedesktop.DBus.Properties.Get", 0, "org.freedesktop.login1.Session", "Active").Store(&active); err != nil {
			continue
		}
		if active.Value() != true {
			continue
		}
		value := uint32((device.Maximum*level + 50) / 100)
		return obj.CallWithContext(ctx, "org.freedesktop.login1.Session.SetBrightness", 0, "backlight", device.Name, value).Err
	}
	return fmt.Errorf("no hay una sesión local activa para ajustar el brillo")
}

// Watch local brightness and power profile changes. Initial readings establish
// baselines and never generate an on-screen notification.
func watchDisplayPower() error {
	var previous = map[string]int{}
	var profile string
	ticker := time.NewTicker(time.Second)
	defer ticker.Stop()
	for {
		devices, _ := readBacklights("/sys/class/backlight")
		next := map[string]int{}
		for _, device := range devices {
			level := (device.Current*100 + device.Maximum/2) / device.Maximum
			next[device.Name] = level
			if old, ok := previous[device.Name]; ok && old != level {
				if err := output(map[string]any{"kind": "brightness", "level": float64(level) / 100, "name": device.Name}); err != nil {
					return err
				}
			}
		}
		previous = next
		if conn, err := dbus.SystemBus(); err == nil {
			ctx, cancel := context.WithTimeout(context.Background(), 500*time.Millisecond)
			var value dbus.Variant
			err = conn.Object("net.hadess.PowerProfiles", "/net/hadess/PowerProfiles").
				CallWithContext(ctx, "org.freedesktop.DBus.Properties.Get", 0, "net.hadess.PowerProfiles", "ActiveProfile").Store(&value)
			cancel()
			if err == nil {
				current, ok := value.Value().(string)
				if ok && current != "" {
					if profile != "" && profile != current {
						if err := output(map[string]any{"kind": "profile", "name": current}); err != nil {
							return err
						}
					}
					profile = current
				}
			} else {
				profile = ""
			}
		}
		<-ticker.C
	}
}

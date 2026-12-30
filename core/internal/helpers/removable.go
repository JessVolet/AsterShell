package helpers

import (
	"context"
	"encoding/json"
	"fmt"
	"os/exec"
	"path/filepath"
	"strings"
	"time"
)

type blockDevice struct {
	Name       string        `json:"name"`
	Type       string        `json:"type"`
	Removable  bool          `json:"rm"`
	Mounts     []string      `json:"mountpoints"`
	Filesystem string        `json:"fstype"`
	Size       uint64        `json:"size"`
	Children   []blockDevice `json:"children"`
}

func removableDevices() ([]blockDevice, error) {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	data, err := exec.CommandContext(ctx, "lsblk", "--json", "--bytes", "--paths", "--output", "NAME,TYPE,RM,MOUNTPOINTS,FSTYPE,SIZE").Output()
	if err != nil {
		return nil, err
	}
	var inventory struct {
		Devices []blockDevice `json:"blockdevices"`
	}
	if err := json.Unmarshal(data, &inventory); err != nil {
		return nil, err
	}
	result := []blockDevice{}
	var collect func(blockDevice, bool)
	collect = func(d blockDevice, removable bool) {
		removable = removable || d.Removable
		if removable && (d.Type == "part" || d.Type == "disk") && d.Filesystem != "" && d.Filesystem != "swap" {
			d.Children = nil
			result = append(result, d)
		}
		for _, child := range d.Children {
			collect(child, removable)
		}
	}
	for _, d := range inventory.Devices {
		collect(d, false)
	}
	return result, nil
}

func removableOperation(args []string) error {
	if len(args) != 2 || (args[0] != "mount" && args[0] != "unmount") {
		return fmt.Errorf("operación inválida")
	}
	devices, err := removableDevices()
	if err != nil {
		return err
	}
	allowed := removableAllowed(devices, args[0], args[1])
	if !allowed {
		return fmt.Errorf("el volumen no permite esta operación segura")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 45*time.Second)
	defer cancel()
	if err := exec.CommandContext(ctx, "udisksctl", args[0], "--block-device", args[1]).Run(); err != nil {
		return fmt.Errorf("udisks no autorizó o no pudo completar la operación: %w", err)
	}
	return output(map[string]bool{"ok": true})
}

func removableAllowed(devices []blockDevice, operation, name string) bool {
	for _, d := range devices {
		if d.Name != name || !strings.HasPrefix(d.Name, "/dev/") {
			continue
		}
		if operation == "mount" {
			return len(d.Mounts) == 0
		}
		if operation != "unmount" || len(d.Mounts) == 0 {
			return false
		}
		for _, mount := range d.Mounts {
			clean := filepath.Clean(mount)
			if !strings.HasPrefix(clean, "/run/media/") && !strings.HasPrefix(clean, "/media/") {
				return false
			}
		}
		return true
	}
	return false
}

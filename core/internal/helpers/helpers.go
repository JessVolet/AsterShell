package helpers

import (
	"encoding/json"
	"fmt"
	"os"
)

func Run(args []string) error {
	if len(args) == 0 {
		return fmt.Errorf("falta el nombre del servicio")
	}
	var err error
	switch args[0] {
	case "desktop":
		err = desktopCommand(args[1:])
	case "workspace":
		err = workspaceCommand(args[1:])
	case "art":
		err = renderArt(args[1:])
	case "collage":
		err = collage(args[1:])
	case "palette":
		err = palette(args[1:])
	case "check-update":
		err = checkUpdate(args[1:])
	case "install-update":
		err = installUpdate(args[1:])
	case "gamepad":
		err = gamepad()
	case "audio-pulse":
		err = audioPulse()
	case "sleep-lock":
		err = sleepLock(args[1:])
	case "removable-list":
		var devices []blockDevice
		devices, err = removableDevices()
		if err == nil {
			err = output(devices)
		}
	case "removable-action":
		err = removableOperation(args[1:])
	case "storage-paths":
		err = storageForPaths(args[1:])
	case "hardware":
		err = hardware(args[1:])
	case "watch-display-power":
		err = watchDisplayPower()
	case "brightness-info":
		err = brightnessInfo()
	case "brightness-set":
		err = setBrightness(args[1:])
	case "display-info":
		var displays map[string]displayOutput
		displays, err = readDisplays(niriDisplay)
		if err == nil {
			err = output(displays)
		}
	case "display-trial":
		err = displayTrial(args[1:])
	case "display-watch":
		err = displayWatch(args[1:])
	default:
		return fmt.Errorf("servicio desconocido: %s", args[0])
	}
	if err != nil {
		return err
	}
	return nil
}

func output(v any) error { return json.NewEncoder(os.Stdout).Encode(v) }

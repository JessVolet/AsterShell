package helpers

import (
	"encoding/binary"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"
	"unsafe"

	"golang.org/x/sys/unix"
)

var buttons = map[uint16]string{0x130: "BTN_SOUTH", 0x131: "BTN_EAST", 0x133: "BTN_NORTH", 0x134: "BTN_WEST", 0x136: "BTN_TL", 0x137: "BTN_TR", 0x13b: "BTN_START", 0x220: "BTN_DPAD_UP", 0x221: "BTN_DPAD_DOWN", 0x222: "BTN_DPAD_LEFT", 0x223: "BTN_DPAD_RIGHT"}

func hatButton(code uint16, dir int32) string {
	if dir == 0 {
		return ""
	}
	if code == 0x10 {
		if dir < 0 {
			return "BTN_DPAD_LEFT"
		}
		return "BTN_DPAD_RIGHT"
	}
	if dir < 0 {
		return "BTN_DPAD_UP"
	}
	return "BTN_DPAD_DOWN"
}

func isGamepad(path string) bool {
	data, err := os.ReadFile(filepath.Join(path, "device/capabilities/key"))
	if err != nil {
		return false
	}
	words := strings.Fields(string(data))
	bit := func(n int) bool {
		i := len(words) - 1 - n/(strconv.IntSize)
		if i < 0 {
			return false
		}
		v, err := strconv.ParseUint(words[i], 16, strconv.IntSize)
		return err == nil && v&(uint64(1)<<uint(n%strconv.IntSize)) != 0
	}
	return bit(0x130) && bit(0x131)
}

func gamepad() error {
	devices := map[string]int{}
	hats := map[[2]int]int32{}
	defer func() {
		for _, fd := range devices {
			unix.Close(fd)
		}
	}()
	type event struct {
		Time       unix.Timeval
		Type, Code uint16
		Value      int32
	}
	size := int(unsafe.Sizeof(event{}))
	buf := make([]byte, size*64)
	next := time.Time{}
	for {
		if time.Now().After(next) {
			paths, _ := filepath.Glob("/sys/class/input/event*")
			for _, p := range paths {
				if _, ok := devices[p]; ok || !isGamepad(p) {
					continue
				}
				fd, err := unix.Open("/dev/input/"+filepath.Base(p), unix.O_RDONLY|unix.O_NONBLOCK|unix.O_CLOEXEC, 0)
				if err == nil {
					devices[p] = fd
				}
			}
			next = time.Now().Add(2 * time.Second)
		}
		polls := make([]unix.PollFd, 0, len(devices))
		for _, fd := range devices {
			polls = append(polls, unix.PollFd{Fd: int32(fd), Events: unix.POLLIN})
		}
		_, err := unix.Poll(polls, 250)
		if err != nil && err != unix.EINTR {
			return err
		}
		for _, p := range polls {
			if p.Revents == 0 {
				continue
			}
			fd := int(p.Fd)
			n, err := unix.Read(fd, buf)
			if err == unix.EAGAIN {
				continue
			}
			if err != nil || n == 0 {
				unix.Close(fd)
				for path, f := range devices {
					if f == fd {
						delete(devices, path)
					}
				}
				delete(hats, [2]int{fd, 0x10})
				delete(hats, [2]int{fd, 0x11})
				continue
			}
			offset := size - 8
			for i := 0; i+size <= n; i += size {
				kind := binary.NativeEndian.Uint16(buf[i+offset:])
				code := binary.NativeEndian.Uint16(buf[i+offset+2:])
				value := int32(binary.NativeEndian.Uint32(buf[i+offset+4:]))
				name := ""
				if kind == 1 && (value == 0 || value == 1) {
					name = buttons[code]
					if name != "" && value == 0 {
						name = "!" + name
					}
				}
				if kind == 3 && (code == 0x10 || code == 0x11) {
					dir := int32(0)
					if value < 0 {
						dir = -1
					}
					if value > 0 {
						dir = 1
					}
					key := [2]int{fd, int(code)}
					previous := hats[key]
					if previous != dir {
						if old := hatButton(code, previous); old != "" {
							fmt.Println("!" + old)
						}
						name = hatButton(code, dir)
						hats[key] = dir
					}
				}
				if name != "" {
					fmt.Println(name)
				}
			}
		}
	}
}

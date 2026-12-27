#!/usr/bin/env python3
"""Read navigation buttons and hats from accessible Linux gamepads, without grabbing them."""
import glob
import os
import select
import sys
import time
from pathlib import Path
from gamepad_a import EVENT, is_gamepad

BUTTONS = {
    0x130: "BTN_SOUTH", 0x131: "BTN_EAST", 0x133: "BTN_NORTH", 0x134: "BTN_WEST",
    0x136: "BTN_TL", 0x13b: "BTN_START", 0x220: "BTN_DPAD_UP", 0x221: "BTN_DPAD_DOWN",
    0x222: "BTN_DPAD_LEFT", 0x223: "BTN_DPAD_RIGHT",
}
HATS = {0x10: ("BTN_DPAD_LEFT", "BTN_DPAD_RIGHT"),
        0x11: ("BTN_DPAD_UP", "BTN_DPAD_DOWN")}


def navigation_event(kind, code, value, hats, device):
    """Translate an evdev event into a single navigation press."""
    if kind == 1 and value == 1:
        return BUTTONS.get(code)
    if kind == 3 and code in HATS:
        direction = -1 if value < 0 else 1 if value > 0 else 0
        key = (device, code)
        previous = hats.get(key, 0)
        hats[key] = direction
        if direction and direction != previous:
            return HATS[code][0 if direction < 0 else 1]
    return None


def main():
    devices, hats = {}, {}
    next_scan = 0
    try:
        while True:
            now = time.monotonic()
            if now >= next_scan:
                for path in glob.glob("/sys/class/input/event*"):
                    if path in devices or not is_gamepad(path):
                        continue
                    try:
                        devices[path] = os.open("/dev/input/" + Path(path).name,
                                                os.O_RDONLY | os.O_NONBLOCK)
                    except OSError:
                        pass
                next_scan = now + 2
            ready, _, _ = select.select(list(devices.values()), [], [], 0.25)
            for fd in ready:
                try:
                    data = os.read(fd, EVENT.size * 64)
                    if not data:
                        raise OSError("disconnected")
                    for offset in range(0, len(data) - EVENT.size + 1, EVENT.size):
                        _, _, kind, code, value = EVENT.unpack_from(data, offset)
                        button = navigation_event(kind, code, value, hats, fd)
                        if button:
                            print(button, flush=True)
                except BlockingIOError:
                    pass
                except OSError:
                    path = next((p for p, value in devices.items() if value == fd), None)
                    if path:
                        os.close(devices.pop(path))
                        hats.pop((fd, 0x10), None)
                        hats.pop((fd, 0x11), None)
    finally:
        for fd in devices.values():
            os.close(fd)


if __name__ == "__main__":
    main()

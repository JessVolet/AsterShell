#!/usr/bin/env python3
"""Report presses of the south face button on readable Linux gamepads."""
import glob
import os
import select
import struct
import time
from pathlib import Path

EVENT = struct.Struct("llHHi")
BTN_SOUTH = 0x130
BTN_EAST = 0x131
WORD_BITS = struct.calcsize("L") * 8


def is_gamepad(event_path):
    try:
        words = (Path(event_path) / "device/capabilities/key").read_text().split()
        bits = sum(int(word, 16) << (i * WORD_BITS)
                   for i, word in enumerate(reversed(words)))
        return bool(bits & (1 << BTN_SOUTH) and bits & (1 << BTN_EAST))
    except (OSError, ValueError):
        return False


def main():
    devices = {}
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
                        raise OSError("device disconnected")
                    for offset in range(0, len(data) - EVENT.size + 1, EVENT.size):
                        _, _, kind, code, value = EVENT.unpack_from(data, offset)
                        if kind == 1 and code == BTN_SOUTH and value == 1:
                            print("a", flush=True)
                except BlockingIOError:
                    pass
                except OSError:
                    path = next((p for p, value in devices.items() if value == fd), None)
                    if path:
                        os.close(devices.pop(path))
    finally:
        for fd in devices.values():
            os.close(fd)


if __name__ == "__main__":
    main()

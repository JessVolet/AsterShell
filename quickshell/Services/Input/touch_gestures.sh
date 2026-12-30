#!/usr/bin/env bash
# Global multi-touch gesture listener using libinput debug-events.
# Intended for real touchscreen devices (e.g., RP5). Requires membership in
# the "input" group (or running with permission to read /dev/input/event*).
#
# Gestures:
#   - 3-finger horizontal swipe -> Niri focus-column-left / right
#   - 3-finger vertical swipe   -> Niri focus-workspace-up / down
#   - 3-finger quick tap        -> toggle Aster Shell virtualKeyboard (IPC)
#   - 4-finger quick tap        -> Niri toggle-overview
set -euo pipefail

shell_dir="${ASTER_SHELL_DIR:-$HOME/Projects/AsterShell/quickshell}"
ipc_target="${ASTER_THREE_FINGER_IPC:-virtualKeyboard}"
ipc_fn="${ASTER_THREE_FINGER_FN:-toggle}"

command -v libinput >/dev/null 2>&1 || { echo "libinput no está instalado" >&2; exit 1; }

exec python3 -u - "$shell_dir" "$ipc_target" "$ipc_fn" <<'PY'
import math, os, re, shutil, subprocess, sys

shell_dir, ipc_target, ipc_fn = sys.argv[1], sys.argv[2], sys.argv[3]
SWIPE_THRESHOLD = 10.0  # percentage units from libinput normalized coordinates (0..100)
TAP_MAX_MOVE = 6.0
TAP_MAX_S = 0.40

points = {}
starts = {}
max_move = 0.0
peak = 0
start_center = None
start_time = 0.0
fired = False

def build_ipc_cmd():
    vshell_bin = os.environ.get("VSHELL_EXECUTABLE") or shutil.which("vshell")
    if vshell_bin:
        return [vshell_bin, "ipc", "call", ipc_target, ipc_fn]
    for bin_name in ("quickshell", "qs"):
        found = shutil.which(bin_name)
        if found:
            return [found, "ipc", "-p", shell_dir, "call", ipc_target, ipc_fn]
    return ["vshell", "ipc", "call", ipc_target, ipc_fn]

def centroid():
    n = len(points)
    if not n:
        return None
    return (sum(p[0] for p in points.values()) / n, sum(p[1] for p in points.values()) / n)

def reset():
    global points, starts, max_move, peak, start_center, start_time, fired
    points = {}
    starts = {}
    max_move = 0.0
    peak = 0
    start_center = None
    start_time = 0.0
    fired = False

def run(cmd, label):
    print(f"[gesture] {label} -> {' '.join(cmd)}", flush=True)
    subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

# libinput prints an optional repeat count column before the timestamp, e.g.:
#  event4   TOUCH_DOWN              +3.297s  0 (0) 80.00/51.56 (864.00/990.00mm)
#  event4   TOUCH_MOTION         2  +2.089s  0 (0) 39.54/47.08 (427.00/904.00mm)
#  event4   TOUCH_UP                +2.424s  0 (0)
re_down_move = re.compile(r'TOUCH_(DOWN|MOTION)\s+(?:\d+\s+)?\+([0-9.]+)s\s+(\d+)\s+\(\d+\)\s+([0-9.]+)/([0-9.]+)')
re_up = re.compile(r'TOUCH_UP\s+(?:\d+\s+)?\+([0-9.]+)s\s+(\d+)')

print("[gesture] Escuchando libinput debug-events...", flush=True)
proc = subprocess.Popen(["libinput", "debug-events"], stdout=subprocess.PIPE, text=True, bufsize=1)
try:
    for line in proc.stdout:
        if "TOUCH_CANCEL" in line:
            reset()
            continue
        m = re_down_move.search(line)
        if m:
            kind, t_s, slot, x_s, y_s = m.group(1), float(m.group(2)), int(m.group(3)), float(m.group(4)), float(m.group(5))
            points[slot] = (x_s, y_s)
            if kind == "DOWN":
                starts[slot] = (x_s, y_s)
                if len(points) > peak:
                    peak = len(points)
                if len(points) >= 3 and start_center is None:
                    start_center = centroid()
                    start_time = t_s
            else:
                st = starts.get(slot)
                if st is not None:
                    d = math.hypot(x_s - st[0], y_s - st[1])
                    if d > max_move:
                        max_move = d
                if not fired and len(points) == 3 and peak == 3 and start_center is not None:
                    cx, cy = centroid()
                    dx, dy = cx - start_center[0], cy - start_center[1]
                    if math.hypot(dx, dy) >= SWIPE_THRESHOLD:
                        fired = True
                        if abs(dx) >= abs(dy):
                            act = "focus-column-right" if dx < 0 else "focus-column-left"
                        else:
                            act = "focus-workspace-down" if dy < 0 else "focus-workspace-up"
                        run(["niri", "msg", "action", act], f"3f {act}")
            continue
        m = re_up.search(line)
        if m:
            t_s, slot = float(m.group(1)), int(m.group(2))
            points.pop(slot, None)
            if not points:
                if not fired and max_move <= TAP_MAX_MOVE and 0.0 <= (t_s - start_time) <= TAP_MAX_S:
                    if peak == 3:
                        run(build_ipc_cmd(), "3f tap")
                    elif peak == 4:
                        run(["niri", "msg", "action", "toggle-overview"], "4f overview")
                reset()
finally:
    proc.terminate()
PY

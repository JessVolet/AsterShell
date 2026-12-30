#!/usr/bin/env bash
# Global multi-touch gesture listener using libinput debug-events.
# Intended for real touchscreen devices (e.g., RP5). Requires membership in
# the "input" group (or running with permission to read /dev/input/event*).
#
# Gestures:
#   - 2-finger horizontal swipe -> Niri focus-column-left / right
#   - 2-finger vertical swipe   -> Niri focus-workspace-up / down
#   - 3-finger quick tap        -> toggle Aster Shell virtualKeyboard (IPC)
set -euo pipefail

shell_dir="${ASTER_SHELL_DIR:-$HOME/Projects/AsterShell/quickshell}"
ipc_target="${ASTER_THREE_FINGER_IPC:-virtualKeyboard}"
ipc_fn="${ASTER_THREE_FINGER_FN:-toggle}"

command -v libinput >/dev/null 2>&1 || { echo "libinput no está instalado" >&2; exit 1; }

exec python3 -u - "$shell_dir" "$ipc_target" "$ipc_fn" <<'PY'
import math, os, re, shutil, subprocess, sys

shell_dir, ipc_target, ipc_fn = sys.argv[1], sys.argv[2], sys.argv[3]
SWIPE_THRESHOLD = 14.0  # mm-ish units from libinput normalized coordinates
TAP_MAX_MOVE = 6.0
TAP_MAX_S = 0.35

def build_ipc_cmd():
    vshell_bin = os.environ.get("VSHELL_EXECUTABLE") or shutil.which("vshell")
    if vshell_bin:
        return [vshell_bin, "ipc", "call", ipc_target, ipc_fn]
    for bin_name in ("quickshell", "qs"):
        found = shutil.which(bin_name)
        if found:
            return [found, "ipc", "-p", shell_dir, "call", ipc_target, ipc_fn]
    return ["vshell", "ipc", "call", ipc_target, ipc_fn]

points = {}
peak = 0
start_center = None
start_time = 0.0
fired = False

def centroid():
    n = len(points)
    if not n:
        return None
    return (sum(p[0] for p in points.values()) / n, sum(p[1] for p in points.values()) / n)

def reset():
    global points, peak, start_center, start_time, fired
    points = {}
    peak = 0
    start_center = None
    start_time = 0.0
    fired = False

def run(cmd):
    subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

# Example lines:
#  event4   TOUCH_DOWN  +0.123s  0 (0) 45.12/32.87 (...)
#  event4   TOUCH_MOTION +0.150s 0 (0) 48.10/32.87 (...)
#  event4   TOUCH_UP    +0.200s  0 (0)
re_down_move = re.compile(r'TOUCH_(DOWN|MOTION)\s+\+([0-9.]+)s\s+(\d+)\s+\(\d+\)\s+([0-9.]+)/([0-9.]+)')
re_up = re.compile(r'TOUCH_UP\s+\+([0-9.]+)s\s+(\d+)')

proc = subprocess.Popen(["libinput", "debug-events"], stdout=subprocess.PIPE, text=True)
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
                if len(points) > peak:
                    peak = len(points)
                if len(points) >= 2 and start_center is None:
                    start_center = centroid()
                    start_time = t_s
            elif not fired and len(points) == 2 and peak == 2 and start_center is not None:
                cx, cy = centroid()
                dx, dy = cx - start_center[0], cy - start_center[1]
                if math.hypot(dx, dy) >= SWIPE_THRESHOLD:
                    fired = True
                    if abs(dx) >= abs(dy):
                        run(["niri", "msg", "action", "focus-column-right" if dx < 0 else "focus-column-left"])
                    else:
                        run(["niri", "msg", "action", "focus-workspace-down" if dy < 0 else "focus-workspace-up"])
            continue
        m = re_up.search(line)
        if m:
            t_s, slot = float(m.group(1)), int(m.group(2))
            cur = centroid()
            points.pop(slot, None)
            if not points:
                if not fired and peak == 3 and cur is not None and start_center is not None:
                    moved = math.hypot(cur[0] - start_center[0], cur[1] - start_center[1])
                    if moved <= TAP_MAX_MOVE and 0.0 <= (t_s - start_time) <= TAP_MAX_S:
                        run(build_ipc_cmd())
                reset()
finally:
    proc.terminate()
PY

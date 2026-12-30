#!/usr/bin/env bash
# Global multi-touch gesture listener using libinput debug-events.
# Reads action mappings live from ~/.config/aster-shell/touch-gestures.json
# (auto-reloaded whenever the file's mtime changes).
#
# Requires membership in the "input" group (or permission on /dev/input/event*).
set -euo pipefail

shell_dir="${ASTER_SHELL_DIR:-$HOME/Projects/AsterShell/quickshell}"
cfg_path="${ASTER_GESTURES_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/aster-shell/touch-gestures.json}"

command -v libinput >/dev/null 2>&1 || { echo "libinput no está instalado" >&2; exit 1; }

exec python3 -u - "$shell_dir" "$cfg_path" <<'PY'
import json, math, os, re, shutil, subprocess, sys

shell_dir, cfg_path = sys.argv[1], sys.argv[2]
SWIPE_THRESHOLD = 10.0  # percentage units from libinput normalized coordinates (0..100)
TAP_MAX_MOVE = 6.0
TAP_MAX_S = 0.40

DEFAULTS = {
    "swipe3_up": "overview",
    "swipe3_down": "launcher",
    "swipe3_left": "column-right",
    "swipe3_right": "column-left",
    "tap3": "keyboard",
    "swipe4_up": "workspace-down",
    "swipe4_down": "workspace-up",
    "swipe4_left": "none",
    "swipe4_right": "none",
    "tap4": "overview",
}

cached_cfg = dict(DEFAULTS)
cached_mtime = None

def load_config():
    global cached_cfg, cached_mtime
    try:
        st = os.stat(cfg_path)
        if st.st_mtime != cached_mtime:
            with open(cfg_path, "r", encoding="utf-8") as f:
                data = json.load(f)
            if isinstance(data, dict):
                merged = dict(DEFAULTS)
                for k, v in data.items():
                    if k in DEFAULTS and isinstance(v, str):
                        merged[k] = v
                cached_cfg = merged
                cached_mtime = st.st_mtime
                print(f"[gesture] Config recargada desde {cfg_path}", flush=True)
    except FileNotFoundError:
        cached_cfg = dict(DEFAULTS)
        cached_mtime = None
    except Exception as exc:
        print(f"[gesture] Error leyendo config: {exc}", flush=True)
    return cached_cfg

def ipc_cmd(target, fn):
    vshell_bin = os.environ.get("VSHELL_EXECUTABLE") or shutil.which("vshell")
    if vshell_bin:
        return [vshell_bin, "ipc", "call", target, fn]
    for bin_name in ("quickshell", "qs"):
        found = shutil.which(bin_name)
        if found:
            return [found, "ipc", "-p", shell_dir, "call", target, fn]
    return ["vshell", "ipc", "call", target, fn]

def action_to_cmd(action):
    niri = {
        "overview": ["niri", "msg", "action", "toggle-overview"],
        "column-left": ["niri", "msg", "action", "focus-column-left"],
        "column-right": ["niri", "msg", "action", "focus-column-right"],
        "workspace-up": ["niri", "msg", "action", "focus-workspace-up"],
        "workspace-down": ["niri", "msg", "action", "focus-workspace-down"],
        "fullscreen": ["niri", "msg", "action", "fullscreen-window"],
        "close": ["niri", "msg", "action", "close-window"],
    }
    if action in niri:
        return niri[action]
    ipc = {
        "keyboard": ("virtualKeyboard", "toggle"),
        "launcher": ("vshell", "toggle"),
        "island": ("externalIsland", "toggle"),
        "control": ("externalIsland", "openControl"),
        "actions": ("windowActions", "toggle"),
    }
    if action in ipc:
        return ipc_cmd(*ipc[action])
    return None

def trigger(gesture_key):
    cfg = load_config()
    action = cfg.get(gesture_key, "none")
    cmd = action_to_cmd(action)
    if not cmd:
        return
    print(f"[gesture] {gesture_key} -> {action} ({' '.join(cmd)})", flush=True)
    subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

points = {}
starts = {}
max_move = 0.0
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
    global points, starts, max_move, peak, start_center, start_time, fired
    points = {}
    starts = {}
    max_move = 0.0
    peak = 0
    start_center = None
    start_time = 0.0
    fired = False

re_down_move = re.compile(r'TOUCH_(DOWN|MOTION)\s+(?:\d+\s+)?\+([0-9.]+)s\s+(\d+)\s+\(\d+\)\s+([0-9.]+)/([0-9.]+)')
re_up = re.compile(r'TOUCH_UP\s+(?:\d+\s+)?\+([0-9.]+)s\s+(\d+)')

load_config()
print(f"[gesture] Escuchando libinput debug-events (config: {cfg_path})...", flush=True)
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
                if not fired and len(points) in (3, 4) and peak == len(points) and start_center is not None:
                    cx, cy = centroid()
                    dx, dy = cx - start_center[0], cy - start_center[1]
                    if math.hypot(dx, dy) >= SWIPE_THRESHOLD:
                        fired = True
                        if abs(dx) >= abs(dy):
                            direction = "left" if dx < 0 else "right"
                        else:
                            direction = "up" if dy < 0 else "down"
                        trigger(f"swipe{peak}_{direction}")
            continue
        m = re_up.search(line)
        if m:
            t_s, slot = float(m.group(1)), int(m.group(2))
            points.pop(slot, None)
            if not points:
                if not fired and max_move <= TAP_MAX_MOVE and 0.0 <= (t_s - start_time) <= TAP_MAX_S:
                    if peak == 3:
                        trigger("tap3")
                    elif peak == 4:
                        trigger("tap4")
                reset()
finally:
    proc.terminate()
PY

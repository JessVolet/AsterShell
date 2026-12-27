#!/usr/bin/env bash
set -euo pipefail
base=$1
mkdir -p "$base/home" "$base/real-data" "$base/captures" "$XDG_CONFIG_HOME/dconsole"
python3 - "$XDG_CONFIG_HOME/dconsole/config.json" "$ASTER_DCONSOLE_SOCKET" "$base" <<'PY'
import json, sys
from pathlib import Path
path, sock, base = sys.argv[1:]
Path(path).write_text(json.dumps({
    "ipc": {"socket_path": sock}, "db": {"path": base + "/real-data/library.db"},
    "gamepad": {"auto_sleep_minutes": 0},
    "capture": {"output_dir": base + "/captures", "screenshot_dir": base + "/captures"},
    "social": {"now_playing": {"enabled": False}},
}))
PY
# Keep host PID numbering so Niri and Dconsole can match the test window.
# The sandbox has no host input devices or network and only the fixture is writable.
exec bwrap --die-with-parent --unshare-net --ro-bind / / \
    --dev /dev --bind "$base" "$base" -- \
    env HOME="$base/home" DBUS_SESSION_BUS_ADDRESS="unix:path=$base/no-session-bus" \
    QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software dconsole daemon

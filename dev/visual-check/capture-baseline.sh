#!/usr/bin/env bash
set -euo pipefail
helpers="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
project="$(cd -- "$helpers/../.." && pwd)"
revision="${ASTER_BASELINE_REVISION:-c7375786faaf010ea46f4187a605124208858c3e}"
output="${1:-$project/.dev-state/migration-baseline}"
for command in git gamescope niri quickshell python3 timeout; do
    command -v "$command" >/dev/null || { echo "Falta $command" >&2; exit 1; }
done
[[ -n "${WAYLAND_DISPLAY:-}" && -n "${XDG_RUNTIME_DIR:-}" ]] || { echo "Se necesita Wayland" >&2; exit 1; }
host="$WAYLAND_DISPLAY"
[[ "$host" = /* ]] || host="$XDG_RUNTIME_DIR/$host"
mkdir -p -- "$output"
output="$(cd -- "$output" && pwd)"
work="$(mktemp -d /tmp/aster-baseline-XXXXXXXX)"
cleanup() { chmod -R u+w -- "$work" 2>/dev/null || true; rm -rf -- "$work"; }
trap cleanup EXIT
mkdir -p "$work/snapshot" "$work/helpers"
git -C "$project" archive "$revision" | tar -x -C "$work/snapshot"
git -C "$project" rev-parse "$revision" > "$output/revision.txt"
cp "$helpers/parent-inner.sh" "$work/helpers/"
# Add capture-only IPC to the archived copy. The working tree remains untouched.
python3 - "$work/snapshot/shell.qml" <<'PY'
from pathlib import Path
import sys
path = Path(sys.argv[1])
source = path.read_text()
marker = '        function library() { root.panel = "library" }'
assert marker in source
source = source.replace(marker, marker + '''
        function baselineView(view: string) {
            root.setGameOverlay(false)
            root.lockPreviewOpen=false
            root.panel=""
            if (view === "library") root.panel="library"
            else if (view === "detail") { root.panel="library"; libraryView.openDetail() }
            else if (view === "settings") root.openSystem("general")
            else if (view === "status") root.openStatus()
            else if (view === "media") root.panel="media"
            else if (view === "overlay") root.setGameOverlay(true)
            else if (view === "lock-preview") root.lockPreviewOpen=true
        }''', 1)
path.write_text(source)
PY
cat > "$work/helpers/child-inner.sh" <<'SCRIPT'
#!/usr/bin/env bash
set -eu
printf '%s\n' "$NIRI_SOCKET" > "$ASTER_VISUAL_BASE/niri-socket"
printf '%s\n' "$WAYLAND_DISPLAY" > "$ASTER_VISUAL_BASE/wayland-display"
exec quickshell --path "$ASTER_VISUAL_PROJECT" > "$ASTER_VISUAL_BASE/shell.log" 2>&1
SCRIPT
chmod +x "$work/helpers/"*.sh
mkdir -p "$work/bin"
cat > "$work/bin/python3" <<'SCRIPT'
#!/usr/bin/env bash
for arg in "$@"; do
    if [[ "$arg" == *gamepad_navigation.py || "$arg" == *gamepad_a.py ]]; then
        exec sleep 60
    fi
done
exec /usr/bin/python3 "$@"
SCRIPT
chmod +x "$work/bin/python3"
cat > "$work/case.sh" <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
base=$1; width=$2; height=$3
export ASTER_VISUAL_BASE="$base" ASTER_VISUAL_PROJECT="$ASTER_BASELINE_SNAPSHOT"
export XDG_STATE_HOME="$base/state" XDG_CONFIG_HOME="$base/config" XDG_CACHE_HOME="$base/cache"
export XDG_DATA_HOME="$base/data" HOME="$base/home" PATH="$ASTER_BASELINE_BIN:$PATH"
export DBUS_SESSION_BUS_ADDRESS="unix:path=$base/no-session-bus"
export DBUS_SYSTEM_BUS_ADDRESS="unix:path=$base/no-system-bus"
export ASTER_DCONSOLE_SOCKET="$base/dc.sock" ASTER_GAME_OVERLAY=1 ASTER_ISOLATED_NIRI=1
export QT_QPA_PLATFORM=wayland QT_SCALE_FACTOR=1
mkdir -p "$HOME" "$XDG_STATE_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"
python3 "$ASTER_BASELINE_MOCK" "$base" > "$base/mock.log" 2>&1 &
mock=$!
env -u NIRI_SOCKET -u WAYLAND_DISPLAY niri --config "$ASTER_BASELINE_PARENT_CONFIG" -- "$ASTER_VISUAL_HELPERS/parent-inner.sh" "$base" > "$base/niri.log" 2>&1 &
compositor=$!
cleanup() {
    if [[ -s "$base/niri-socket" ]]; then NIRI_SOCKET="$(cat "$base/niri-socket")" timeout 3 niri msg action quit --skip-confirmation >/dev/null 2>&1 || true; fi
    if [[ -s "$base/parent-socket" ]]; then NIRI_SOCKET="$(cat "$base/parent-socket")" timeout 3 niri msg action quit --skip-confirmation >/dev/null 2>&1 || true; fi
    kill "$compositor" "$mock" 2>/dev/null || true
    wait "$compositor" "$mock" 2>/dev/null || true
}
trap cleanup EXIT
python3 "$ASTER_BASELINE_RESIZE" "$width" "$height"
touch "$base/ready"
for i in $(seq 1 150); do [[ -s "$base/niri-socket" ]] && break; sleep .1; done
export XDG_RUNTIME_DIR="$base/child-runtime" NIRI_SOCKET="$(cat "$base/niri-socket")"
export WAYLAND_DISPLAY="$(cat "$base/wayland-display")"
sleep 4
for view in home library detail settings status media overlay lock-preview; do
    timeout 5 quickshell ipc --path "$ASTER_VISUAL_PROJECT" call vshell baselineView "$view"
    sleep 1
    niri msg action screenshot-screen --path "$base/$view.png" -p false
    sleep .5
    [[ -s "$base/$view.png" ]]
done
SCRIPT
chmod +x "$work/case.sh"
export ASTER_VISUAL_HELPERS="$work/helpers" ASTER_BASELINE_SNAPSHOT="$work/snapshot"
export ASTER_BASELINE_BIN="$work/bin" ASTER_BASELINE_MOCK="$helpers/mock-dconsole.py"
export ASTER_BASELINE_RESIZE="$helpers/xresize.py" ASTER_BASELINE_PARENT_CONFIG="$helpers/parent.kdl"
for spec in "1280 720" "1920 1080"; do
    read -r width height <<< "$spec"
    base="$work/$width"
    mkdir -p "$base/runtime" "$output/$width"
    chmod 700 "$base/runtime"
    env -u NIRI_SOCKET -u HYPRLAND_INSTANCE_SIGNATURE XDG_RUNTIME_DIR="$base/runtime" WAYLAND_DISPLAY="$host" \
        timeout -k 5 60 gamescope --backend wayland --expose-wayland -W "$width" -H "$height" -w "$width" -h "$height" \
        -- "$work/case.sh" "$base" "$width" "$height" > "$base/gamescope.log" 2>&1 || {
            tail -30 "$base/gamescope.log" >&2
            exit 1
        }
    cp "$base/"*.png "$output/$width/"
    echo "Referencia $width guardada en $output"
done

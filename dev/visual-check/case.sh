#!/usr/bin/env bash
set -eu
base=$1; width=$2; height=$3; mode=$4
project="$ASTER_VISUAL_PROJECT"
export ASTER_VISUAL_BASE="$base" ASTER_PROJECT_DIR="$project" ASTER_EMBEDDED=1 ASTER_GAME_OVERLAY=1
export ASTER_ISOLATED_NIRI=1 ASTER_DISABLE_LOCAL_GAMEPAD=1
if [[ "${ASTER_VISUAL_REAL_DCONSOLE:-0}" == 1 ]]; then
    # Only the sandboxed daemon below can receive this opt-in.
    export ASTER_NIRI_GRAB_GAMEPAD=1
    export ASTER_NIRI_CAPTURE_DIR="$base/captures"
fi
export WINIT_X11_SCALE_FACTOR=1 QT_SCALE_FACTOR=1 QT_AUTO_SCREEN_SCALE_FACTOR=0
export ASTER_DCONSOLE_SOCKET="$base/dc.sock"
export ASTER_LOCK_DEBUG_LOG="$base/lock.log"
export DBUS_SYSTEM_BUS_ADDRESS="unix:path=$base/no-system-bus"
export XDG_STATE_HOME="$base/state" XDG_CONFIG_HOME="$base/config" XDG_CACHE_HOME="$base/cache" XDG_DATA_HOME="$base/data"
mkdir -p "$XDG_STATE_HOME/quickshell/by-shell/aster-shell" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"
scale="${ASTER_VISUAL_SCALE:-100}"
[[ "$scale" =~ ^[0-9]+$ ]] && (( scale >= 80 && scale <= 140 )) || exit 1
wallpaper=""
if [[ -n "${ASTER_VISUAL_WALLPAPER:-}" ]]; then
    python3 "$ASTER_VISUAL_HELPERS/wallpaper.py" "$width" "$height" "$ASTER_VISUAL_WALLPAPER" "$base/wallpaper.png"
    wallpaper="file://$base/wallpaper.png"
fi
python3 - "$XDG_STATE_HOME/quickshell/by-shell/aster-shell/preferences.json" "$mode" "$scale" "$wallpaper" <<'PY'
import json, sys
from pathlib import Path
path, mode, scale, wallpaper = sys.argv[1:]
Path(path).write_text(json.dumps({"appearance": mode, "reduceMotion": True,
                                 "uiScalePercent": int(scale), "backgroundUrl": wallpaper}))
PY
"$project/core/bin/vshell" helper palette --config "$project/theme/matugen.toml" --color '#9c548d' --mode "$([[ "$mode" == light ]] && echo light || echo dark)" --output "$XDG_STATE_HOME/quickshell/by-shell/aster-shell/palette.json" > "$base/palette.log"
daemon=""
if [[ "${ASTER_VISUAL_REAL_DCONSOLE:-0}" != 1 ]]; then
    python3 "$ASTER_VISUAL_HELPERS/mock-dconsole.py" "$base" > "$base/mock.log" 2>&1 &
    daemon=$!
fi
env -u WAYLAND_DISPLAY niri --config "$ASTER_VISUAL_HELPERS/parent.kdl" -- "$ASTER_VISUAL_HELPERS/parent-inner.sh" "$base" > "$base/niri.log" 2>&1 &
compositor=$!
cleanup() {
 if [[ -s "$base/niri-socket" ]]; then NIRI_SOCKET="$(cat "$base/niri-socket")" timeout 3 niri msg action quit --skip-confirmation >/dev/null 2>&1 || true; fi
 if [[ -s "$base/parent-socket" ]]; then NIRI_SOCKET="$(cat "$base/parent-socket")" timeout 3 niri msg action quit --skip-confirmation >/dev/null 2>&1 || true; fi
 kill "$compositor" ${daemon:+"$daemon"} 2>/dev/null || true
 wait "$compositor" ${daemon:+"$daemon"} 2>/dev/null || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
python3 "$ASTER_VISUAL_HELPERS/xresize.py" "$width" "$height" > "$base/xresize.log" 2>&1
touch "$base/ready"
for i in $(seq 1 150); do [[ -s "$base/niri-socket" ]] && break; sleep .1; done
export XDG_RUNTIME_DIR="$base/child-runtime"
export NIRI_SOCKET="$(cat "$base/niri-socket")"
export WAYLAND_DISPLAY="$(cat "$base/wayland-display")"
if [[ "${ASTER_VISUAL_REAL_DCONSOLE:-0}" == 1 ]]; then
    "$ASTER_VISUAL_HELPERS/real-dconsole.sh" "$base" > "$base/daemon.log" 2>&1 &
    daemon=$!
    for i in $(seq 1 100); do
        [[ -S "$ASTER_DCONSOLE_SOCKET" ]] && break
        kill -0 "$daemon" 2>/dev/null || { cat "$base/daemon.log" >&2; exit 1; }
        sleep .1
    done
    [[ -S "$ASTER_DCONSOLE_SOCKET" ]] || exit 1
    python3 "$project/dev/launch-demo-game.py"
    python3 "$ASTER_VISUAL_HELPERS/verify-real-session.py" "$ASTER_DCONSOLE_SOCKET" > "$base/real-session.json"
fi
sleep 5
niri msg -j windows > "$base/windows.json"
niri msg -j layers > "$base/layers.json"
niri msg -j outputs > "$base/outputs.json"
niri msg action screenshot-screen --path "$base/home.png" -p false
sleep 1
"$project/core/bin/vshell" ipc call vshell state > "$base/state.json"
"$project/core/bin/vshell" ipc call vshell library
sleep 2
niri msg action screenshot-screen --path "$base/library.png" -p false
sleep 1
"$project/core/bin/vshell" ipc call vshell detail
sleep 2
"$project/core/bin/vshell" ipc call vshell state > "$base/detail-state.json"
niri msg action screenshot-screen --path "$base/detail.png" -p false
sleep 1
"$project/core/bin/vshell" ipc call vshell home
"$project/core/bin/vshell" ipc call vshell lockPreview
sleep 2
"$project/core/bin/vshell" ipc call vshell state > "$base/preview-state.json"
niri msg action screenshot-screen --path "$base/lock-preview.png" -p false
sleep 1
"$project/core/bin/vshell" ipc call vshell home
"$project/core/bin/vshell" ipc call vshell media
sleep 1
niri msg action screenshot-screen --path "$base/media.png" -p false
"$project/core/bin/vshell" ipc call vshell state > "$base/media-state.json"
"$project/core/bin/vshell" ipc call vshell status battery
sleep 1
niri msg action screenshot-screen --path "$base/status.png" -p false
"$project/core/bin/vshell" ipc call vshell state > "$base/status-state.json"
"$project/core/bin/vshell" ipc call vshell settings
sleep 1
niri msg action screenshot-screen --path "$base/settings.png" -p false
"$project/core/bin/vshell" ipc call vshell state > "$base/settings-state.json"
"$project/core/bin/vshell" ipc call vshell home
"$project/core/bin/vshell" ipc call vshell edit
sleep 1
"$project/core/bin/vshell" ipc call vshell state > "$base/edit-state.json"
"$project/core/bin/vshell" ipc call vshell home
sleep 1
if [[ "${ASTER_VISUAL_REAL_DCONSOLE:-0}" == 1 ]]; then
    niri msg -j windows > "$base/game-windows.json"
    game_window=$(python3 - "$base/game-windows.json" <<'PY'
import json, sys
windows = json.load(open(sys.argv[1]))
print(next(w["id"] for w in windows if w.get("title") == "Aster · Juego de prueba"))
PY
)
    niri msg action focus-window --id "$game_window"
    sleep 1
    niri msg -j windows > "$base/focused-game.json"
fi
"$project/core/bin/vshell" ipc call vshell toggle
"$project/core/bin/vshell" ipc call vshell state > "$base/overlay-state.json"
sleep 1
niri msg action screenshot-screen --path "$base/overlay.png" -p false
sleep 1
if [[ "${ASTER_VISUAL_REAL_DCONSOLE:-0}" == 1 ]]; then
    niri msg -j layers > "$base/overlay-layers.json"
    python3 "$ASTER_VISUAL_HELPERS/verify-real-session.py" "$ASTER_DCONSOLE_SOCKET" --window > "$base/game-compositor.json"
    "$project/core/bin/vshell" ipc call vshell capture
    for i in $(seq 1 100); do
        compgen -G "$base/captures/*.png" >/dev/null && break
        sleep .1
    done
    compgen -G "$base/captures/*.png" >/dev/null || { echo 'No se guardó la captura del juego' >&2; exit 1; }
    "$project/core/bin/vshell" ipc call vshell state > "$base/capture-state.json"
    python3 "$ASTER_VISUAL_HELPERS/verify-real-session.py" "$ASTER_DCONSOLE_SOCKET" --stop > "$base/stopped-session.json"
    "$project/core/bin/vshell" ipc call vshell close
fi
if [[ "${ASTER_VISUAL_LOCK_TEST:-0}" == 1 ]]; then
    # Only acquire a lock on the nested compositor created by this test.
    [[ "$XDG_RUNTIME_DIR" == "$base/child-runtime" &&
       "$NIRI_SOCKET" == "$XDG_RUNTIME_DIR/"* && -S "$NIRI_SOCKET" &&
       "$WAYLAND_DISPLAY" != */* && -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ]] || exit 1
    "$project/core/bin/vshell" ipc call vshell close
    "$project/core/bin/vshell" ipc call vshell lock
    for i in $(seq 1 80); do
        "$project/core/bin/vshell" ipc call vshell state > "$base/lock-state.json"
        if python3 -c 'import json,sys; sys.exit(not json.load(open(sys.argv[1]))["locked"])' "$base/lock-state.json"; then
            break
        fi
        sleep .1
    done
    python3 -c 'import json,sys; assert json.load(open(sys.argv[1]))["locked"]' "$base/lock-state.json"
fi
touch "$base/case-ok"

#!/usr/bin/env bash
set -euo pipefail
: "${ASTER_PROJECT_DIR:?}" "${ASTER_NIRI_STATE_DIR:?}" "${ASTER_NIRI_RUNTIME:?}"
if [[ -z "${NIRI_SOCKET:-}" || "$NIRI_SOCKET" != "$ASTER_NIRI_RUNTIME/"* || ! -S "$NIRI_SOCKET" ]]; then
    printf 'No se pudo verificar el socket del niri anidado: %s\n' "${NIRI_SOCKET:-sin socket}" >&2
    exit 1
fi
state="$ASTER_NIRI_STATE_DIR"
mkdir -p -- "$state/config/dconsole" "$state/data" "$state/cache" "$state/state" "$state/captures"
export ASTER_DCONSOLE_SOCKET="$ASTER_NIRI_RUNTIME/dconsole.sock"
export ASTER_NIRI_CAPTURE_DIR="$state/captures"
export ASTER_GAME_OVERLAY=1 ASTER_ISOLATED_NIRI=1
export XDG_STATE_HOME="$state/state"
# Dconsole's Guide command is split on whitespace, so use a short executable in the runtime directory.
cat > "$ASTER_NIRI_RUNTIME/toggle" <<'SCRIPT'
#!/usr/bin/env bash
exec quickshell ipc --path "$ASTER_PROJECT_DIR" call vshell toggle
SCRIPT
chmod 700 "$ASTER_NIRI_RUNTIME/toggle"
python3 - "$state/config/dconsole/config.json" "$ASTER_DCONSOLE_SOCKET" "$state" "$ASTER_NIRI_RUNTIME/toggle" <<'PY'
import json, sys
path, sock, state, toggle = sys.argv[1:]
config = {
    "ipc": {"socket_path": sock},
    "db": {"path": state + "/data/dconsole.db"},
    "gamepad": {"overlay_toggle_cmd": toggle, "auto_sleep_minutes": 0},
    "capture": {"screenshot_dir": state + "/captures", "output_dir": state + "/captures"},
    "social": {"now_playing": {"enabled": False}},
}
with open(path, "w") as f:
    json.dump(config, f, indent=2)
PY
daemon_pid=""
cleanup() {
    if [[ -n "$daemon_pid" ]]; then
        kill "$daemon_pid" 2>/dev/null || true
        wait "$daemon_pid" 2>/dev/null || true
    fi
    if [[ -S "${NIRI_SOCKET:-}" ]]; then
        niri msg action quit --skip-confirmation >/dev/null 2>&1 || true
    fi
}
trap cleanup EXIT
if command -v dconsole >/dev/null 2>&1; then
    env XDG_CONFIG_HOME="$state/config" XDG_DATA_HOME="$state/data" XDG_CACHE_HOME="$state/cache" \
        dconsole daemon >"$state/dconsole.log" 2>&1 &
    daemon_pid=$!
    for ((i=0; i<50; i++)); do
        [[ -S "$ASTER_DCONSOLE_SOCKET" ]] && break
        if ! kill -0 "$daemon_pid" 2>/dev/null; then
            printf 'Dconsole terminó. Consulta %s/dconsole.log\n' "$state" >&2
            break
        fi
        sleep 0.1
    done
    if [[ "${ASTER_NIRI_DEMO:-0}" == 1 && -S "$ASTER_DCONSOLE_SOCKET" ]]; then
        python3 "$ASTER_PROJECT_DIR/dev/launch-demo-game.py" || printf 'No se pudo lanzar el juego de prueba.\n' >&2
    fi
else
    printf 'Dconsole no está instalado. Se usará la entrada local del mando.\n' >&2
fi
QT_QPA_PLATFORM=wayland "$ASTER_PROJECT_DIR/dev/run-shell.sh"

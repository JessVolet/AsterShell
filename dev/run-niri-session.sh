#!/usr/bin/env bash
set -euo pipefail
: "${ASTER_PROJECT_DIR:?}" "${ASTER_NIRI_STATE_DIR:?}" "${ASTER_NIRI_RUNTIME:?}"
if [[ -z "${NIRI_SOCKET:-}" || "$NIRI_SOCKET" != "$ASTER_NIRI_RUNTIME/"* || ! -S "$NIRI_SOCKET" ]]; then
    printf 'No se pudo verificar el socket del niri anidado: %s\n' "${NIRI_SOCKET:-sin socket}" >&2
    exit 1
fi
state="$ASTER_NIRI_STATE_DIR"
if [[ "${ASTER_NIRI_OWNED:-0}" == 1 ]]; then
    printf '%s\n' "$$" > "$ASTER_NIRI_RUNTIME/session.pid"
fi
mkdir -p -- "$state/config/dconsole" "$state/data" "$state/cache" "$state/state" "$state/captures"
export ASTER_DCONSOLE_SOCKET="$ASTER_NIRI_RUNTIME/dconsole.sock"
if [[ -n "${ASTER_STATE_PANEL_URL:-}" ]]; then
    export ASTER_DCONSOLE_SOCKET=/tmp/aster-state-panel-dconsole.sock
    if [[ ! -S "$ASTER_DCONSOLE_SOCKET" ]]; then
        printf 'Inicia primero dev/state-panel/server.py.\n' >&2
        exit 1
    fi
fi
export ASTER_NIRI_CAPTURE_DIR="$state/captures"
export ASTER_GAME_OVERLAY=1
if [[ "${ASTER_NIRI_OWNED:-0}" == 1 ]]; then
    export ASTER_ISOLATED_NIRI=1
fi
export XDG_STATE_HOME="$state/state"
# Dconsole's Guide command is split on whitespace, so use a short executable in the runtime directory.
cat > "$ASTER_NIRI_RUNTIME/toggle" <<'SCRIPT'
#!/usr/bin/env bash
exec "$ASTER_PROJECT_DIR/core/bin/vshell" ipc call vshell toggle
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
from pathlib import Path
home = Path.home()
roms = home / "Games/Roms"
cores = Path("/usr/lib64/libretro")
usercores = home / ".config/retroarch/cores"
mapping = {
    "GBA": ("gba", cores / "mgba_libretro.so"),
    "NES": ("nes", cores / "nestopia_libretro.so"),
    "SNES": ("snes", cores / "bsnes_mercury_performance_libretro.so"),
    "N64": ("n64", usercores / "mupen64plus_next_libretro.so"),
    "NDS": ("nds", cores / "desmume2015_libretro.so"),
    "PSONE": ("ps1", cores / "pcsx_rearmed_libretro.so"),
}
config["library"] = {"rom_dirs": [
    {"path": str(roms / folder), "console": console,
     "extensions": ["cue"] if folder == "PSONE" else [],
     "launch_cmd": f"retroarch --fullscreen -L {core} \"{{rom}}\""}
    for folder, (console, core) in mapping.items()
]}
config["library"]["rom_dirs"].append({
    "path": str(home / "Games/Arcade"), "console": "arcade",
    "extensions": ["zip"], "launch_cmd": f"retroarch --fullscreen -L {usercores / 'fbneo_libretro.so'} {{rom}}"
})
with open(path, "w") as f:
    json.dump(config, f, indent=2)
PY
daemon_pid=""
shell_pid=""
auth_agent_pid=""
cleanup() {
    if [[ -n "$shell_pid" ]]; then
        kill -TERM "$shell_pid" 2>/dev/null || true
        wait "$shell_pid" 2>/dev/null || true
    fi
    if [[ -n "$daemon_pid" ]]; then
        kill "$daemon_pid" 2>/dev/null || true
        wait "$daemon_pid" 2>/dev/null || true
    fi
    if [[ -n "$auth_agent_pid" ]]; then
        kill "$auth_agent_pid" 2>/dev/null || true
        wait "$auth_agent_pid" 2>/dev/null || true
    fi
    if [[ "${ASTER_NIRI_OWNED:-0}" == 1 && -S "${NIRI_SOCKET:-}" ]]; then
        niri msg action quit --skip-confirmation >/dev/null 2>&1 || true
    fi
    if [[ "${ASTER_NIRI_OWNED:-0}" == 1 ]]; then
        rm -f -- "$ASTER_NIRI_RUNTIME/session.pid"
    fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
# La sesión nativa necesita un agente para las autorizaciones del sistema.
if [[ "${ASTER_NIRI_OWNED:-0}" != 1 && -x /usr/libexec/lxqt-policykit-agent ]] &&
   ! pgrep -u "$(id -u)" -f '^/usr/libexec/lxqt-policykit-agent( |$)' >/dev/null; then
    /usr/libexec/lxqt-policykit-agent >"$state/polkit-agent.log" 2>&1 &
    auth_agent_pid=$!
fi
if [[ -n "${ASTER_STATE_PANEL_URL:-}" ]]; then
    printf 'Usando Dconsole simulado en %s\n' "$ASTER_DCONSOLE_SOCKET"
elif command -v dconsole >/dev/null 2>&1; then
    if [[ "${ASTER_NIRI_OWNED:-0}" != 1 && -S "$ASTER_DCONSOLE_SOCKET" ]] && \
       env XDG_CONFIG_HOME="$state/config" dconsole status >/dev/null 2>&1; then
        printf 'Reutilizando Dconsole en %s\n' "$ASTER_DCONSOLE_SOCKET"
    else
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
    fi
    if [[ "${ASTER_NIRI_DEMO:-0}" == 1 && -S "$ASTER_DCONSOLE_SOCKET" ]]; then
        python3 "$ASTER_PROJECT_DIR/dev/launch-demo-game.py" || printf 'No se pudo lanzar el juego de prueba.\n' >&2
    fi
else
    printf 'Dconsole no está instalado. Se usará la entrada local del mando.\n' >&2
fi
QT_QPA_PLATFORM=wayland "$ASTER_PROJECT_DIR/dev/run-shell.sh" &
shell_pid=$!
wait "$shell_pid" || true
# En la sesión nativa el supervisor puede reiniciarse fuera del proceso
# original y sin las variables de la sesión anidada. Mantener Dconsole vivo
# durante toda la sesión de Niri permite que la nueva shell se reconecte.
if [[ "${ASTER_NIRI_OWNED:-0}" != 1 ]]; then
    shell_pid=""
    while [[ -S "${NIRI_SOCKET:-}" ]]; do
        if [[ -n "$daemon_pid" ]] && ! kill -0 "$daemon_pid" 2>/dev/null; then
            wait "$daemon_pid" 2>/dev/null || true
            env XDG_CONFIG_HOME="$state/config" XDG_DATA_HOME="$state/data" XDG_CACHE_HOME="$state/cache" \
                dconsole daemon >>"$state/dconsole.log" 2>&1 &
            daemon_pid=$!
        fi
        sleep 2
    done
    exit 0
fi
# Dux restarts detached supervisors after an update. Keep the nested
# compositor alive while that supervisor belongs to this private session.
previous_pid="$shell_pid"
shell_pid=""
while true; do
    for ((i=0; i<60; i++)); do
        for socket in "$ASTER_NIRI_RUNTIME"/vshell-*.sock; do
            [[ -S "$socket" ]] || continue
            candidate="${socket##*/vshell-}"
            candidate="${candidate%.sock}"
            if [[ "$candidate" =~ ^[0-9]+$ && "$candidate" != "$previous_pid" ]] && \
                grep -zFxq "ASTER_NIRI_RUNTIME=$ASTER_NIRI_RUNTIME" "/proc/$candidate/environ" 2>/dev/null; then
                shell_pid="$candidate"
                break 2
            fi
        done
        sleep .1
    done
    [[ -n "$shell_pid" ]] || break
    previous_pid="$shell_pid"
    while grep -zFxq "ASTER_NIRI_RUNTIME=$ASTER_NIRI_RUNTIME" "/proc/$shell_pid/environ" 2>/dev/null; do
        sleep .5
    done
    shell_pid=""
done

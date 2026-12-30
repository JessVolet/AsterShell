#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
for executable in niri; do
    command -v "$executable" >/dev/null 2>&1 || { printf 'Falta %s.\n' "$executable" >&2; exit 1; }
done
if [[ -z "${WAYLAND_DISPLAY:-}" || -z "${XDG_RUNTIME_DIR:-}" ]]; then
    printf 'Se necesita una sesión Wayland activa.\n' >&2
    exit 1
fi
host_runtime="$XDG_RUNTIME_DIR"
host_display="$WAYLAND_DISPLAY"
[[ "$host_display" = /* ]] || host_display="$host_runtime/$host_display"
private_runtime="$(mktemp -d /tmp/aster-niri-XXXXXXXX)"
chmod 700 "$private_runtime"
niri_pid=""
cleanup() {
    # The session launcher may outlive the compositor after an interrupted run.
    if [[ -f "$private_runtime/session.pid" ]]; then
        read -r session_pid < "$private_runtime/session.pid" || true
        if [[ "${session_pid:-}" =~ ^[0-9]+$ ]] && \
            grep -zFxq "ASTER_NIRI_RUNTIME=$private_runtime" "/proc/$session_pid/environ" 2>/dev/null; then
            kill -TERM "$session_pid" 2>/dev/null || true
            for ((i=0; i<50; i++)); do
                grep -zFxq "ASTER_NIRI_RUNTIME=$private_runtime" "/proc/$session_pid/environ" 2>/dev/null || break
                sleep 0.1
            done
        fi
    fi
    if [[ -n "$niri_pid" ]]; then
        kill -TERM "$niri_pid" 2>/dev/null || true
        wait "$niri_pid" 2>/dev/null || true
    fi
    # Dux extracts its embedded UI read-only inside this private directory.
    chmod -R u+w -- "$private_runtime" 2>/dev/null || true
    rm -rf -- "$private_runtime"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
state_dir="${ASTER_NIRI_STATE_DIR:-$project_dir/.dev-state/niri}"
mkdir -p -- "$state_dir"
state_dir="$(cd -- "$state_dir" && pwd)"
# The nested compositor gets its own runtime socket directory. Its parent is the host display.
env -u NIRI_SOCKET -u HYPRLAND_INSTANCE_SIGNATURE \
    WAYLAND_DISPLAY="$host_display" XDG_RUNTIME_DIR="$private_runtime" \
    PIPEWIRE_RUNTIME_DIR="${PIPEWIRE_RUNTIME_DIR:-$host_runtime}" \
    ASTER_PROJECT_DIR="$project_dir" ASTER_NIRI_STATE_DIR="$state_dir" \
    ASTER_NIRI_RUNTIME="$private_runtime" ASTER_NIRI_OWNED=1 ASTER_GAME_OVERLAY=1 ASTER_ISOLATED_NIRI=1 \
    niri --config "$project_dir/dev/niri.kdl" -- "$project_dir/dev/run-niri-session.sh" &
niri_pid=$!
wait "$niri_pid"
niri_pid=""

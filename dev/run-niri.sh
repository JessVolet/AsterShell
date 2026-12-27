#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
for executable in niri quickshell; do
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
cleanup() { rm -rf -- "$private_runtime"; }
trap cleanup EXIT
state_dir="${ASTER_NIRI_STATE_DIR:-$project_dir/.dev-state/niri}"
mkdir -p -- "$state_dir"
state_dir="$(cd -- "$state_dir" && pwd)"
# The nested compositor gets its own runtime socket directory. Its parent is the host display.
env -u NIRI_SOCKET -u HYPRLAND_INSTANCE_SIGNATURE \
    WAYLAND_DISPLAY="$host_display" XDG_RUNTIME_DIR="$private_runtime" \
    PIPEWIRE_RUNTIME_DIR="${PIPEWIRE_RUNTIME_DIR:-$host_runtime}" \
    ASTER_PROJECT_DIR="$project_dir" ASTER_NIRI_STATE_DIR="$state_dir" \
    ASTER_NIRI_RUNTIME="$private_runtime" ASTER_GAME_OVERLAY=1 ASTER_ISOLATED_NIRI=1 \
    niri --config "$project_dir/dev/niri.kdl" -- "$project_dir/dev/run-niri-session.sh"

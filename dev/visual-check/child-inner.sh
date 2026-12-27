#!/usr/bin/env bash
set -eu
printf '%s\n' "$NIRI_SOCKET" > "$ASTER_VISUAL_BASE/niri-socket"
printf '%s\n' "$WAYLAND_DISPLAY" > "$ASTER_VISUAL_BASE/wayland-display"
exec "$ASTER_VISUAL_PROJECT/dev/run-shell.sh" > "$ASTER_VISUAL_BASE/shell.log" 2>&1

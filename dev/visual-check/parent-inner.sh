#!/usr/bin/env bash
set -eu
base=$1
printf '%s\n' "$NIRI_SOCKET" > "$base/parent-socket"
for i in $(seq 1 100); do [[ -f "$base/ready" ]] && break; sleep .1; done
parent_display="$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY"
mkdir -m 700 "$base/child-runtime"
env XDG_RUNTIME_DIR="$base/child-runtime" WAYLAND_DISPLAY="$parent_display" \
 niri --config "$ASTER_VISUAL_PROJECT/dev/niri.kdl" -- "$ASTER_VISUAL_HELPERS/child-inner.sh" > "$base/child.log" 2>&1

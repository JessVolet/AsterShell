#!/usr/bin/env bash
set -euo pipefail
helpers="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
project="$(cd -- "$helpers/../.." && pwd)"
for command in gamescope niri python3 timeout; do
    command -v "$command" >/dev/null || { echo "Falta $command" >&2; exit 1; }
done
if [[ "${ASTER_VISUAL_REAL_DCONSOLE:-0}" == 1 ]]; then
    for command in bwrap dconsole quickshell; do
        command -v "$command" >/dev/null || { echo "Falta $command" >&2; exit 1; }
    done
fi
python3 -c 'import PIL, ctypes.util; assert ctypes.util.find_library("X11")'
[[ -n "${WAYLAND_DISPLAY:-}" && -n "${XDG_RUNTIME_DIR:-}" ]] || { echo "Se necesita una sesión Wayland." >&2; exit 1; }
[[ -x "$project/core/bin/vshell" ]] || { echo "Ejecuta make build primero." >&2; exit 1; }
host="$WAYLAND_DISPLAY"
[[ "$host" = /* ]] || host="$XDG_RUNTIME_DIR/$host"
output="${1:-$project/.dev-state/visual-check/$(date +%Y%m%d-%H%M%S)}"
mkdir -p -- "$output"
output="$(cd -- "$output" && pwd)"
work="$(mktemp -d /tmp/aster-vc-XXXXXXXX)"
cleanup() {
    chmod -R u+w -- "$work" 2>/dev/null || true
    rm -rf -- "$work"
}
trap cleanup EXIT
export ASTER_VISUAL_PROJECT="$project" ASTER_VISUAL_HELPERS="$helpers"
cases=("1280 720 dark" "1280 720 light" "1280 720 amoled" "1920 1080 dark" "1920 1080 light" "1920 1080 amoled")
if [[ "${ASTER_VISUAL_QUICK:-0}" == 1 ]]; then cases=("1280 720 dark"); fi
failed=0
for spec in "${cases[@]}"; do
    read -r width height mode <<< "$spec"
    name="${width}-${mode}"
    if [[ "${ASTER_VISUAL_SCALE:-100}" != 100 ]]; then name+="-${ASTER_VISUAL_SCALE}pct"; fi
    if [[ -n "${ASTER_VISUAL_WALLPAPER:-}" ]]; then name+="-${ASTER_VISUAL_WALLPAPER}"; fi
    case_dir="$work/$name"
    mkdir -p "$case_dir/runtime" "$output/$name"
    chmod 700 "$case_dir/runtime"
    if env -u NIRI_SOCKET -u HYPRLAND_INSTANCE_SIGNATURE XDG_RUNTIME_DIR="$case_dir/runtime" WAYLAND_DISPLAY="$host" \
        timeout -k 5 55 gamescope --backend wayland --expose-wayland \
        -W "$width" -H "$height" -w "$width" -h "$height" -- "$helpers/case.sh" "$case_dir" "$width" "$height" "$mode" \
        > "$case_dir/gamescope.log" 2>&1 && \
        python3 "$helpers/verify.py" "$case_dir" "$width" "$height"; then
        echo "OK $name"
    else
        echo "FALLO $name" >&2
        failed=1
    fi
    for file in home.png library.png detail.png lock-preview.png overlay.png media.png status.png settings.png outputs.json windows.json layers.json state.json detail-state.json preview-state.json media-state.json status-state.json settings-state.json edit-state.json overlay-state.json lock-state.json real-session.json stopped-session.json game-windows.json focused-game.json overlay-layers.json daemon.log niri.log child.log shell.log lock.log gamescope.log mock.log; do
        [[ ! -f "$case_dir/$file" ]] || cp -- "$case_dir/$file" "$output/$name/"
    done
    if [[ -d "$case_dir/captures" ]]; then cp -R -- "$case_dir/captures" "$output/$name/"; fi
    [[ ! -f "$case_dir/capture-state.json" ]] || cp -- "$case_dir/capture-state.json" "$output/$name/"
    [[ ! -f "$case_dir/game-compositor.json" ]] || cp -- "$case_dir/game-compositor.json" "$output/$name/"
done
echo "Resultados: $output"
exit "$failed"

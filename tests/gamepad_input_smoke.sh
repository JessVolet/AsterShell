#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
mkdir -p "$temp/config/Services/Input" "$temp/runtime"
chmod 700 "$temp/runtime"
cp "$root/quickshell/Services/Input/GamepadInput.qml" "$temp/config/Services/Input/"
cp "$root/quickshell/Services/Input/StickNavigation.js" "$temp/config/Services/Input/"
sed 's#../quickshell/Services/Input#./Services/Input#' "$root/tests/gamepad_input_smoke.qml" > "$temp/config/shell.qml"
XDG_RUNTIME_DIR="$temp/runtime" QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=generic \
    QT_QUICK_BACKEND=software timeout 8s qs -p "$temp/config" --no-color > "$temp/output" 2>&1 || true
cat "$temp/output"
grep -q GAMEPAD_INPUT_OK "$temp/output"

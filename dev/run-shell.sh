#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
# Qt 6.11 Wayland can repeatedly log text-input surface focus mismatches.
# Keep all other Qt and Quickshell warnings visible.
if [[ "${ASTER_SHOW_TEXTINPUT_WARNINGS:-0}" != 1 ]]; then
    export QT_LOGGING_RULES="${QT_LOGGING_RULES:+${QT_LOGGING_RULES};}qt.qpa.wayland.textinput.warning=false"
fi
exec quickshell --path "$project_dir" "$@"

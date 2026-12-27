#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
# Qt 6.11 Wayland can repeatedly log text-input surface focus mismatches.
# Keep all other Qt and Quickshell warnings visible.
if [[ "${ASTER_SHOW_TEXTINPUT_WARNINGS:-0}" != 1 ]]; then
    export QT_LOGGING_RULES="${QT_LOGGING_RULES:+${QT_LOGGING_RULES};}qt.qpa.wayland.textinput.warning=false"
fi
if [[ ! -x "$project_dir/core/bin/vshell" ]]; then
    if [[ "${ASTER_EMBEDDED:-0}" == 1 ]]; then
        make -C "$project_dir/core" build
    else
        make -C "$project_dir/core" dev
    fi
fi
if [[ "${ASTER_EMBEDDED:-0}" == 1 ]]; then
    exec "$project_dir/core/bin/vshell" run "$@"
fi
exec "$project_dir/core/bin/vshell" --root "$project_dir" run "$@"

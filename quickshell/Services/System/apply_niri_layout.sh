#!/usr/bin/env bash
# Opt-in Niri layout helper with automatic backup of the user's config.kdl.
# Usage:
#   apply_niri_layout.sh enable <gaps> <border_width> <corner_radius>
#   apply_niri_layout.sh update <gaps> <border_width> <corner_radius>
#   apply_niri_layout.sh disable
#   apply_niri_layout.sh restore
set -euo pipefail

cfg_dir="${XDG_CONFIG_HOME:-$HOME/.config}/niri"
cfg_file="$cfg_dir/config.kdl"
layout_file="$cfg_dir/aster-layout.kdl"
orig_backup="$cfg_file.aster-original"
include_line='include "aster-layout.kdl"'

mode="${1:-}"
clamp() {
    local val="${1:-0}" lo="$2" hi="$3"
    [[ "$val" =~ ^[0-9]+$ ]] || val="$lo"
    (( val < lo )) && val="$lo"
    (( val > hi )) && val="$hi"
    echo "$val"
}

write_layout() {
    local gaps border radius
    gaps="$(clamp "${1:-8}" 0 32)"
    border="$(clamp "${2:-2}" 0 8)"
    radius="$(clamp "${3:-16}" 0 32)"
    mkdir -p "$cfg_dir"
    cat > "$layout_file" <<EOF
// Generado por Aster Shell (opt-in). Desactiva en Configuración → Isla dinámica.
layout {
    gaps $gaps
    border {
        $( [[ "$border" -eq 0 ]] && echo "off" || echo "width $border" )
    }
    focus-ring {
        off
    }
}
window-rule {
    geometry-corner-radius $radius
    clip-to-geometry true
}
EOF
}

reload_niri() {
    if command -v niri >/dev/null 2>&1; then
        niri msg action load-config-file >/dev/null 2>&1 || true
    fi
}

case "$mode" in
    enable)
        [[ -f "$cfg_file" ]] || { echo "No existe $cfg_file" >&2; exit 1; }
        if [[ ! -f "$orig_backup" ]]; then
            cp -p "$cfg_file" "$orig_backup"
        fi
        cp -p "$cfg_file" "$cfg_file.aster-backup-$(date +%Y%m%d%H%M%S)"
        write_layout "${2:-8}" "${3:-2}" "${4:-16}"
        if ! grep -Fqx "$include_line" "$cfg_file"; then
            printf '\n%s\n' "$include_line" >> "$cfg_file"
        fi
        reload_niri
        echo "OK: activado con respaldo en $orig_backup"
        ;;
    update)
        write_layout "${2:-8}" "${3:-2}" "${4:-16}"
        reload_niri
        echo "OK: layout actualizado"
        ;;
    disable)
        if [[ -f "$cfg_file" ]]; then
            grep -Fvx "$include_line" "$cfg_file" > "$cfg_file.tmp"
            mv "$cfg_file.tmp" "$cfg_file"
        fi
        rm -f "$layout_file"
        reload_niri
        echo "OK: desactivado (config.kdl conservado)"
        ;;
    restore)
        [[ -f "$orig_backup" ]] || { echo "No hay backup original en $orig_backup" >&2; exit 1; }
        cp -p "$orig_backup" "$cfg_file"
        rm -f "$layout_file"
        reload_niri
        echo "OK: restaurado desde $orig_backup"
        ;;
    *)
        echo "Uso: $0 enable|update|disable|restore [gaps] [border] [radius]" >&2
        exit 2
        ;;
esac

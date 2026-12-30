#!/usr/bin/env bash
# Read-only checks for the application launcher and Flatpak provider.
set -u
printf '=== Sistema ===\n'
uname -m
if [[ -r /etc/os-release ]]; then
    grep '^PRETTY_NAME=' /etc/os-release || true
fi
printf '\n=== Herramientas en PATH ===\n'
for tool in vshell quickshell gtk-launch gio flatpak niri; do
    if command -v "$tool" >/dev/null 2>&1; then
        printf '%s: %s\n' "$tool" "$(command -v "$tool")"
    else
        printf '%s: AUSENTE\n' "$tool"
    fi
done
printf '\n=== Sesión ===\n'
for key in XDG_SESSION_TYPE WAYLAND_DISPLAY NIRI_SOCKET VSHELL_SOCKET ASTER_ISOLATED_NIRI; do
    if [[ -n "${!key:-}" ]]; then
        printf '%s: definido\n' "$key"
    else
        printf '%s: sin definir\n' "$key"
    fi
done
if command -v pgrep >/dev/null 2>&1; then
    printf '\n=== Entorno de Quickshell ===\n'
    while read -r pid; do
        [[ -r "/proc/$pid/environ" ]] || continue
        printf 'PID %s\n' "$pid"
        for key in VSHELL_SOCKET VSHELL_EXECUTABLE NIRI_SOCKET ASTER_ISOLATED_NIRI; do
            if tr '\0' '\n' < "/proc/$pid/environ" 2>/dev/null | grep -q "^${key}="; then
                printf '  %s: definido\n' "$key"
            else
                printf '  %s: sin definir\n' "$key"
            fi
        done
    done < <(pgrep -u "$(id -u)" -x quickshell || true)
fi
if command -v vshell >/dev/null 2>&1; then
    vshell version 2>&1 || true
    vshell status 2>&1 || true
fi
printf '\n=== Flatpak (solo lectura) ===\n'
if command -v flatpak >/dev/null 2>&1; then
    flatpak --version 2>&1 || true
    for scope in user system; do
        printf 'Remotos %s:\n' "$scope"
        flatpak remotes "--$scope" --columns=name 2>&1 || true
    done
else
    printf 'Flatpak no está disponible. La tienda requiere este proveedor.\n'
fi
printf '\nPara ver errores recientes ejecuta: vshell logs --lines 80\n'
printf 'Revisa los registros antes de compartirlos.\n'

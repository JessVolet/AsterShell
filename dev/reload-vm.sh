#!/usr/bin/env bash
# Sync sources to the VM, restart the shell in the active Niri session,
# and put the "Aster Shell" window into fullscreen.
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
"$script_dir/sync-vm.sh" sync

host="${ASTER_SYNC_HOST:-vshell@192.168.122.232}"
remote_path="${ASTER_SYNC_REMOTE:-Projects/AsterShell}"
identity="${ASTER_SYNC_IDENTITY:-$HOME/.ssh/id_ed25519}"
known_hosts="${ASTER_SYNC_KNOWN_HOSTS:-/tmp/aster-vshell-vm-known-hosts}"

ssh -i "$identity" -o "UserKnownHostsFile=$known_hosts" -o BatchMode=yes "$host" bash -s -- "$remote_path" <<'REMOTE'
set -euo pipefail
remote_path="$1"

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
niri_sock="$(ls -t "$XDG_RUNTIME_DIR"/niri.*.sock 2>/dev/null | head -n 1 || true)"
if [[ -z "$niri_sock" ]]; then
    echo "No se encontró NIRI_SOCKET activo en $XDG_RUNTIME_DIR" >&2
    exit 1
fi
export NIRI_SOCKET="$niri_sock"

# Detect WAYLAND_DISPLAY from the running niri socket name (niri.wayland-1.PID.sock).
if [[ "$niri_sock" =~ niri\.([^.]+)\.[0-9]+\.sock ]]; then
    export WAYLAND_DISPLAY="${BASH_REMATCH[1]}"
fi
export DISPLAY="${DISPLAY:-:0}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"

# Restart vshell / quickshell cleanly.
pkill -f "core/bin/vshell run" 2>/dev/null || true
pkill -x quickshell 2>/dev/null || true
sleep 0.6

if [[ -x "$HOME/$remote_path/core/bin/vshell" ]]; then
    setsid "$HOME/$remote_path/core/bin/vshell" --root "$HOME/$remote_path" run -d >/tmp/aster-vshell-reload.log 2>&1 </dev/null &
else
    setsid /usr/bin/quickshell -p "$HOME/$remote_path/quickshell" >/tmp/aster-vshell-reload.log 2>&1 </dev/null &
fi

# Wait for Aster Shell window and switch it to fullscreen.
win_id=""
for _ in $(seq 1 20); do
    win_id="$(niri msg -j windows 2>/dev/null | python3 -c '
import json, sys
for w in json.load(sys.stdin):
    if w.get("title") == "Aster Shell" or w.get("app_id") == "org.quickshell":
        print(w["id"])
        break
' 2>/dev/null || true)"
    if [[ -n "$win_id" ]]; then
        break
    fi
    sleep 0.4
done

if [[ -n "$win_id" ]]; then
    sleep 0.6
    niri msg action focus-window --id "$win_id" 2>/dev/null || true
    # Request fullscreen idempotently. Window width cannot establish the
    # fullscreen state on outputs with different sizes or exclusive zones.
    if ! quickshell ipc --path "$HOME/$remote_path/quickshell" --any-display call vshell ensureFullscreen; then
        echo "No se pudo solicitar pantalla completa a Aster Shell." >&2
        exit 1
    fi
    echo "Pantalla completa solicitada a Aster Shell (window id $win_id)."
else
    echo "Shell reiniciada, pero no se detectó la ventana 'Aster Shell' para fullscreen." >&2
    exit 1
fi
REMOTE

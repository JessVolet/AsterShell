#!/usr/bin/env bash
# Exercise the real supervisor, IPC and QML host with fake software providers.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
base=$(mktemp -d /tmp/aster-apps-e2e-XXXXXX)
pid=
cleanup() {
    if [[ -n "$pid" ]]; then
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    fi
    if [[ "${KEEP_TEST_STATE:-0}" == 1 ]]; then
        echo "Estado de prueba: $base"
    else
        rm -rf -- "$base"
    fi
}
trap cleanup EXIT
mkdir -p "$base"/{runtime,config,state,cache,bin}
chmod 700 "$base/runtime"
if [[ -n "${VSHELL_TEST_BINARY:-}" ]]; then
    binary=$VSHELL_TEST_BINARY
else
    (cd "$root/core" && env GOTOOLCHAIN=go1.27.3 go build -o "$base/vshell" ./cmd/vshell)
    binary="$base/vshell"
fi
cat > "$base/bin/flatpak" <<'PROVIDER'
#!/bin/sh
case "$1" in list|search|remote-ls) exit 0 ;; *) exit 99 ;; esac
PROVIDER
cat > "$base/bin/rpm-ostree" <<'PROVIDER'
#!/bin/sh
if [ "$1" = status ]; then
    printf '%s' '{"deployments":[{"booted":true,"version":"test"}]}'
else
    exit 99
fi
PROVIDER
chmod 700 "$base/bin/"*
export XDG_RUNTIME_DIR="$base/runtime" XDG_CONFIG_HOME="$base/config"
export XDG_STATE_HOME="$base/state" XDG_CACHE_HOME="$base/cache"
export DBUS_SESSION_BUS_ADDRESS="unix:path=$base/no-session"
export DBUS_SYSTEM_BUS_ADDRESS="unix:path=$base/no-system"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software ASTER_ISOLATED_NIRI=1
export PATH="$base/bin:$PATH"
unset WAYLAND_DISPLAY VSHELL_SOCKET NIRI_SOCKET
"$binary" --config "$root/quickshell" run > "$base/shell.log" 2>&1 &
pid=$!
ipc() { quickshell ipc --path "$root/quickshell" --any-display "$@"; }
ready=0
for attempt in $(seq 1 80); do
    if ipc show > "$base/ipc.log" 2>&1 && grep -q 'function software' "$base/ipc.log"; then
        ready=1
        break
    fi
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.25
done
if [[ "$ready" != 1 ]]; then
    cat "$base/shell.log" "$base/ipc.log" >&2
    exit 1
fi
for panel in software recent clock; do
    ipc call vshell "$panel"
    sleep 1
    ipc call vshell state > "$base/state.json"
    node -e 'const s=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));
      if (s.panel!==process.argv[2] || !s.hostedReady || !s.supervisor) process.exit(1)' "$base/state.json" "$panel"
done
if [[ "${MEASURE_HOST:-0}" == 1 ]]; then
    memory_kib() {
        ps -eo pid=,ppid=,rss= | node -e '
          let input=""; process.stdin.on("data",d=>input+=d);
          process.stdin.on("end",()=>{
            const rows=input.trim().split("\n").map(l=>l.trim().split(/\s+/).map(Number));
            const ids=new Set([Number(process.argv[1])]);
            for(let i=0;i<rows.length;i++) for(const [p,pp] of rows) if(ids.has(pp)) ids.add(p);
            console.log(rows.filter(([p])=>ids.has(p)).reduce((n,r)=>n+r[2],0));
          });' "$pid"
    }
    ipc call vshell home
    sleep 1
    echo "RSS agregado en Inicio (KiB): $(memory_kib)"
    for panel in software recent; do
        start=$(date +%s%N)
        ipc call vshell "$panel"
        for attempt in $(seq 1 80); do
            ipc call vshell state > "$base/state.json"
            if node -e 'const s=require(process.argv[1]); process.exit(s.hostedReady && s.panel===process.argv[2] ? 0 : 1)' "$base/state.json" "$panel"; then break; fi
            sleep 0.05
        done
        [[ "$attempt" -lt 80 ]] || exit 1
        end=$(date +%s%N)
        echo "$panel: detección IPC $(((end-start)/1000000)) ms, RSS $(memory_kib) KiB"
        ipc call vshell home
        sleep 1
    done
fi
if grep -R -E 'TypeError:|ReferenceError:|Unable to assign|Binding loop|Cannot assign|Failed to load configuration' "$base/state/vshell/logs"; then
    exit 1
fi
echo "Supervisor, navegación y host QML verificados"

#!/usr/bin/env bash
# Synchronize source trees with a verified common baseline.
set -euo pipefail

remote_path="${ASTER_SYNC_REMOTE:-Projects/AsterShell}"
fingerprint() {
    local directory="$1"
    cd -- "$directory"
    local -a prune=(
        -name .git -o -name .dev-state -o -name node_modules -o -name .cache
        -o -name '.env*' -o -name '*.pem' -o -name '*.key' -o -name 'id_ed25519*'
        -o -path ./core/bin -o -path ./core/internal/shellembed/dist
        -o -path ./core/internal/qtruntimeembed/lib
    )
    # Hash relative paths, file modes, symlink targets and file contents.
    {
        find . -mindepth 1 \( "${prune[@]}" \) -prune -o \
            \( -type d -o -type f -o -type l \) -printf '%m %y %p %l\0' | LC_ALL=C sort -z
        find . \( "${prune[@]}" \) -prune -o -type f -print0 |
            LC_ALL=C sort -z | xargs -0 -r sha256sum --zero
    } | sha256sum | cut -d' ' -f1
}
if [[ "${1:-}" == _fingerprint ]]; then
    remote_path="${2:-$remote_path}"
    [[ "$remote_path" =~ ^[A-Za-z0-9_./-]+$ && "$remote_path" != /* && "/$remote_path/" != */../* ]] || exit 2
    fingerprint "$HOME/$remote_path"
    exit
fi

usage() {
    echo "Uso: $0 status | sync | push | pull | init-push | init-pull [--dry-run]" >&2
    exit 2
}
mode="${1:-status}"
[[ $# -le 2 ]] || usage
case "$mode" in status|sync|push|pull|init-push|init-pull) ;; *) usage ;; esac
dry=0
if [[ $# == 2 ]]; then
    [[ "$2" == --dry-run ]] || usage
    dry=1
fi
host="${ASTER_SYNC_HOST:-vshell@192.168.122.232}"
identity="${ASTER_SYNC_IDENTITY:-$HOME/.ssh/id_ed25519}"
known_hosts="${ASTER_SYNC_KNOWN_HOSTS:-/tmp/aster-vshell-vm-known-hosts}"
[[ "$host" =~ ^[A-Za-z0-9_.@:-]+$ ]] || { echo "Host inválido" >&2; exit 2; }
[[ "$remote_path" =~ ^[A-Za-z0-9_./-]+$ && "$remote_path" != /* && "/$remote_path/" != */../* ]] || { echo "Ruta remota inválida" >&2; exit 2; }
for tool in rsync ssh sha256sum find sort flock; do
    command -v "$tool" >/dev/null || { echo "Falta $tool" >&2; exit 1; }
done
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
state="$repo/.dev-state/rsync"
mkdir -p -- "$state"
exec 9>"$state/lock"
flock -n 9 || { echo "Ya hay una sincronización en curso" >&2; exit 1; }
ssh_opts=(-i "$identity" -o "UserKnownHostsFile=$known_hosts" -o StrictHostKeyChecking=yes -o BatchMode=yes -o ConnectTimeout=8)
printf -v ssh_command '%q ' ssh "${ssh_opts[@]}"
remote_fingerprint() {
    ssh "${ssh_opts[@]}" "$host" bash -s -- _fingerprint "$remote_path" < "${BASH_SOURCE[0]}"
}
local_hash="$(fingerprint "$repo")"
remote_hash="$(remote_fingerprint)"
[[ "$local_hash" =~ ^[0-9a-f]{64}$ && "$remote_hash" =~ ^[0-9a-f]{64}$ ]] || { echo "No se pudieron verificar los árboles" >&2; exit 1; }
# Baselines are specific to the host and remote path.
pair="$(printf '%s\n%s\n' "$host" "$remote_path" | sha256sum | cut -d' ' -f1)"
baseline="$state/$pair.baseline"
save_baseline() { printf '%s\n' "$1" > "$baseline.tmp"; mv -f -- "$baseline.tmp" "$baseline"; }
if [[ "$local_hash" == "$remote_hash" ]]; then
    echo "Sincronizados"
    if [[ "$mode" != status && "$dry" == 0 ]]; then save_baseline "$local_hash"; fi
    exit 0
fi
if [[ "$mode" == sync ]]; then
    [[ -f "$baseline" ]] || { echo "Falta base común. Revisa el primer intercambio con --dry-run." >&2; exit 1; }
    read -r base < "$baseline"
    if [[ "$local_hash" != "$base" && "$remote_hash" != "$base" ]]; then
        echo "Conflicto. Hay cambios en ambos lados. Revisa push y pull con --dry-run." >&2
        exit 1
    elif [[ "$local_hash" != "$base" ]]; then
        mode=push
    else
        mode=pull
    fi
    echo "Dirección elegida: $mode"
fi
if [[ "$mode" == status ]]; then
    if [[ -f "$baseline" ]]; then
        read -r base < "$baseline"
        [[ "$local_hash" == "$base" ]] || echo "Hay cambios locales"
        [[ "$remote_hash" == "$base" ]] || echo "Hay cambios en la VM"
    else
        echo "Sin base común registrada"
    fi
    echo "Los árboles difieren. Usa push/pull --dry-run para inspeccionar o init-push/init-pull para fijar la base."
    exit 0
fi
direction=push
[[ "$mode" == pull || "$mode" == init-pull ]] && direction=pull
if [[ "$mode" != init-* && "$dry" == 0 ]]; then
    [[ -f "$baseline" ]] || { echo "Falta base común. Inspecciona con --dry-run y usa init-push o init-pull." >&2; exit 1; }
    read -r base < "$baseline"
    if [[ "$local_hash" != "$base" && "$remote_hash" != "$base" ]]; then
        echo "Conflicto. Ambos árboles cambiaron desde la última sincronización. Resuélvelo antes de usar init-push/init-pull." >&2
        exit 1
    fi
    if [[ "$direction" == push && "$remote_hash" != "$base" ]] ||
       [[ "$direction" == pull && "$local_hash" != "$base" ]]; then
        echo "El destino tiene cambios nuevos. Usa la dirección contraria." >&2
        exit 1
    fi
fi
excludes=(
    --exclude=.git --exclude=.dev-state --exclude=node_modules --exclude=.cache
    --exclude='.env*' --exclude='*.pem' --exclude='*.key' --exclude='id_ed25519*'
    --exclude=/core/bin/ --exclude=/core/internal/shellembed/dist/
    --exclude=/core/internal/qtruntimeembed/lib/
)
options=(-aic --no-devices --no-specials --no-owner --no-group --no-times --omit-dir-times --delete-delay --delay-updates "${excludes[@]}" -e "$ssh_command")
remote="$host:$remote_path/"
if [[ "$dry" == 1 ]]; then
    options+=(--dry-run)
elif [[ "$direction" == push ]]; then
    remote_home="$(ssh "${ssh_opts[@]}" "$host" 'printf %s "$HOME"')"
    [[ "$remote_home" =~ ^/[A-Za-z0-9_./-]+$ ]] || { echo "HOME remoto inválido" >&2; exit 1; }
    options+=(--backup "--backup-dir=$remote_home/.local/state/aster-rsync-backups/$(date -u +%Y%m%dT%H%M%SZ)-$$")
else
    options+=(--backup "--backup-dir=$state/backups/$(date -u +%Y%m%dT%H%M%SZ)-$$")
fi
if [[ "$direction" == push ]]; then
    rsync "${options[@]}" "$repo/" "$remote"
else
    rsync "${options[@]}" "$remote" "$repo/"
fi
[[ "$dry" == 0 ]] || exit 0
local_hash="$(fingerprint "$repo")"
remote_hash="$(remote_fingerprint)"
if [[ "$local_hash" != "$remote_hash" ]]; then
    echo "La verificación final difiere. No se actualizó la base común. Revisa cambios concurrentes." >&2
    exit 1
fi
save_baseline "$local_hash"
echo "Sincronización verificada por checksum."

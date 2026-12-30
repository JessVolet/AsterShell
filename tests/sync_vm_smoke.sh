#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/local/dev" "$tmp/remote/Projects/AsterShell" "$tmp/bin"
cp "$root/dev/sync-vm.sh" "$tmp/local/dev/"
cat > "$tmp/bin/ssh" <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
while [[ "$1" == -* ]]; do
    case "$1" in -i|-o) shift 2 ;; *) exit 2 ;; esac
done
shift
cd "$FAKE_REMOTE_HOME"
export HOME="$FAKE_REMOTE_HOME"
exec bash -c "$*"
SCRIPT
chmod +x "$tmp/bin/ssh"
export PATH="$tmp/bin:$PATH" FAKE_REMOTE_HOME="$tmp/remote"
export ASTER_SYNC_HOST=fake ASTER_SYNC_IDENTITY="$tmp/key" ASTER_SYNC_KNOWN_HOSTS="$tmp/known"
sync="$tmp/local/dev/sync-vm.sh"
echo original > "$tmp/local/example"
"$sync" init-push >/dev/null
"$sync" status | grep -q Sincronizados
echo remote > "$tmp/remote/Projects/AsterShell/example"
"$sync" sync >/dev/null
grep -q remote "$tmp/local/example"
echo local > "$tmp/local/example"
echo other > "$tmp/remote/Projects/AsterShell/example"
if "$sync" sync >/dev/null 2>&1; then
    echo "No se detectó el conflicto" >&2
    exit 1
fi
grep -q local "$tmp/local/example"
grep -q other "$tmp/remote/Projects/AsterShell/example"
echo SYNC_VM_OK

#!/usr/bin/env bash
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
revision=1e4dee0527af4718b30093e6d2d5c5992ed857b3
source_dir="${DUX_QT_RUNTIME_SRC:-$root/.dev-state/dux-qt-runtime}"
build_dir="${DUX_QT_BUILD_DIR:-$root/.dev-state/dux-qt-runtime-build}"
embed_dir="$root/core/internal/qtruntimeembed/lib"
if [[ ! -d "$source_dir/.git" ]]; then
    if [[ -n "${DUX_QT_RUNTIME_SRC:-}" ]]; then
        printf 'DUX_QT_RUNTIME_SRC debe apuntar a un checkout Git del runtime.\n' >&2
        exit 1
    fi
    mkdir -p -- "$(dirname -- "$source_dir")"
    git clone https://github.com/duxlabs-dev/dux-qt-runtime.git "$source_dir"
    git -C "$source_dir" checkout --detach "$revision"
fi
actual="$(git -C "$source_dir" rev-parse HEAD)"
if [[ "$actual" != "$revision" && -z "${DUX_QT_RUNTIME_SRC:-}" ]] && [[ -z "$(git -C "$source_dir" status --porcelain)" ]]; then
    git -C "$source_dir" fetch origin "$revision"
    git -C "$source_dir" checkout --detach "$revision"
    actual="$(git -C "$source_dir" rev-parse HEAD)"
fi
if [[ "$actual" != "$revision" ]] || [[ -n "$(git -C "$source_dir" status --porcelain)" ]]; then
    printf 'Se requiere el runtime limpio en %s.\n' "$revision" >&2
    exit 1
fi
cmake -S "$source_dir" -B "$build_dir" -GNinja -DCMAKE_BUILD_TYPE=Release -DCMAKE_SKIP_RPATH=ON \
    -DDUX_QT_BASE_COMPAT=OFF -DDISTRIBUTOR=aster-shell-source -DGIT_REVISION="${revision:0:8}"
cmake --build "$build_dir"
mkdir -p -- "$embed_dir"
temporary="$(mktemp "$embed_dir/.runtime-XXXXXX")"
trap 'rm -f -- "$temporary"' EXIT
strip --strip-unneeded -o "$temporary" "$build_dir/src/libdux-qt-runtime.so.0"
chmod 755 "$temporary"
mv -f -- "$temporary" "$embed_dir/libdux-qt-runtime.so.0"
sha256sum "$embed_dir/libdux-qt-runtime.so.0" | cut -c1-16 > "$embed_dir/.dankrev"
printf '%s\n' "$revision" > "$embed_dir/.source-revision"

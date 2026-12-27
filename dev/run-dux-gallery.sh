#!/usr/bin/env bash
set -euo pipefail
project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fixture="$(mktemp -d /tmp/aster-dux-gallery-XXXXXXXX)"
trap 'rm -rf -- "$fixture"' EXIT
cp "$project/dev/dux-gallery/"{shell.qml,palettes.json} "$fixture/"
ln -s "$project/quickshell/DCommon" "$fixture/DCommon"
ln -s "$project/quickshell/Services" "$fixture/Services"
quickshell --path "$fixture"

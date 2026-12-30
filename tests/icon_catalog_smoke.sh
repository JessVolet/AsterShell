#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
mkdir -p "$temp/config" "$temp/runtime"
chmod 700 "$temp/runtime"
ln -s "$root/quickshell/Widgets" "$temp/config/Widgets"
ln -s "$root/quickshell/Services" "$temp/config/Services"
cat > "$temp/config/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "./Widgets" as Widgets
import "./Services/Icons/IconRegistry.js" as Icons
import "./Services/Icons/MaterialVariants.js" as Variants
FloatingWindow {
    implicitWidth: 480
    implicitHeight: 120
    Row {
        Repeater {
            model: ["round", "filled", "outlined", "sharp"]
            Widgets.Glyph {
                required property string modelData
                width: 80; height: 80
                name: "system.settings"
                tint: "white"
                style: modelData
            }
        }
    }
    Timer {
        interval: 1200
        running: true
        onTriggered: {
            if (Icons.resolve("system.settings").length !== 1 ||
                Icons.resolve("brand").length === 0 ||
                Icons.resolve("missing.icon").length !== 0 ||
                Variants.resolve("system.settings", "outlined").length === 0) {
                console.error("ICON_CATALOG_FAILED")
                Qt.exit(1)
            } else {
                console.warn("ICON_CATALOG_OK")
                Qt.quit()
            }
        }
    }
}
QML
XDG_RUNTIME_DIR="$temp/runtime" QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=generic \
    QT_QUICK_BACKEND=software timeout 8s qs -p "$temp/config" --no-color > "$temp/output" 2>&1 || true
cat "$temp/output"
grep -q ICON_CATALOG_OK "$temp/output"
! grep -E 'TypeError|ReferenceError|Unable to assign|is not a type|Failed to load configuration|ICON_CATALOG_FAILED' "$temp/output"

#!/usr/bin/env python3
"""Check palette command routing and queued mode changes without running Matugen."""
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
QML = r'''
import QtQuick
import Quickshell
import "./Services/Theme" as Theme

FloatingWindow {
    implicitWidth: 320
    implicitHeight: 180
    QtObject {
        id: prefs
        property string themeSeed: "#123456"
        property string appearance: "dark"
        property bool useWallpaperColors: true
        property string backgroundUrl: "file:///tmp/test%20wall.png"
    }
    Theme.PaletteController { id: palette; preferences: prefs }
    Timer {
        interval: 100; running: true
        onTriggered: {
            palette.apply("dark")
            palette.setTheme("#abcdef", "light")
            palette.setMode("light")
        }
    }
    Timer {
        interval: 1300; running: true
        onTriggered: {
            if (prefs.themeSeed !== "#abcdef" || prefs.useWallpaperColors || prefs.appearance !== "light")
                console.warn("PALETTE_CONTROLLER_FAIL")
            else console.warn("PALETTE_CONTROLLER_OK")
            Qt.quit()
        }
    }
}
'''
with tempfile.TemporaryDirectory(prefix="aster-palette-") as tmp:
    base = Path(tmp)
    runtime = base / "runtime"
    runtime.mkdir(mode=0o700)
    (base / "Services").symlink_to(ROOT / "quickshell/Services", target_is_directory=True)
    (base / "theme").symlink_to(ROOT / "quickshell/theme", target_is_directory=True)
    (base / "shell.qml").write_text(QML)
    stub = base / "python3"
    stub.write_text('#!/bin/sh\nprintf "%s\\n" "$@" >> "$PALETTE_CALLS"\nsleep 0.2\n')
    stub.chmod(0o700)
    calls = base / "calls"
    env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
               QT_QUICK_BACKEND="software", PATH=str(base) + os.pathsep + os.environ["PATH"],
               PALETTE_CALLS=str(calls))
    result = subprocess.run(["quickshell", "--path", str(base)], env=env,
                            capture_output=True, text=True, timeout=10)
    output = result.stdout + result.stderr
    args = calls.read_text().splitlines() if calls.exists() else []
    if (result.returncode or "PALETTE_CONTROLLER_OK" not in output
            or any(error in output for error in ("PALETTE_CONTROLLER_FAIL", "TypeError:",
                                                   "ReferenceError:", "Unable to assign"))
            or len(args) != 14 or args[1:4] != ["--image", "/tmp/test wall.png", "--mode"]
            or args[4] != "dark" or args[5] != "--output" or args[8:12] != ["--color", "#abcdef", "--mode", "light"]
            or args[12] != "--output" or args[6] != args[13] or not args[6].endswith("palette.json")):
        raise SystemExit(f"{output}\nCalls: {args}")
    print("Palette controller OK")

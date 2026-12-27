#!/usr/bin/env python3
"""Verify library navigation and backend responses without a user profile."""
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
QML = r'''
import QtQuick
import Quickshell
import "./Modules/Library" as Library

FloatingWindow {
    implicitWidth: 640
    implicitHeight: 360
    QtObject {
        id: backend
        property var catalog: [
            {id:1, title:"First", platform:"gba", last_played_at:20},
            {id:2, title:"Second", platform:"gba", last_played_at:10, favorite:true}
        ]
        property bool connected: true
        property int requests: 0
        signal eventReceived(string topic, var payload)
        signal responseReceived(string id, string action, var data, string error)
        function request(action, args) { requests++; return "request-" + requests }
        function refreshCatalog() {}
        function launchGame(game) { return "" }
    }
    Library.LibraryController {
        id: library
        backend: backend
        gridColumns: 2
        viewportHeight: 360
        active: true
    }
    Timer {
        interval: 200; running: true
        onTriggered: {
            function check(ok, label) {
                if (!ok) throw new Error(label)
            }
            try {
                check(library.folders.length === 3 && library.games.length === 2, "folders")
                library.gamepadMove(1, 0)
                check(library.railFocused && library.folderIndex === 1 && library.game.id === 2, "favorites")
                library.gamepadMove(0, 1)
                library.gamepadAccept()
                check(library.selected.id === 2 && !!library.detailRequest, "detail")
                backend.responseReceived(library.detailRequest, "library.detail", {game:{id:2}}, "")
                check(!!library.detail, "detail response")
                library.favorite()
                backend.responseReceived(library.favoriteRequest, "library.favorite", {}, "")
                check(!library.selected.is_favorite, "favorite response")
                library.back()
                check(!library.selected, "back")
                library.selectFolder(2)
                library.selectGame(1)
                check(library.game.id === 2 && library.carouselOffset === 0, "platform")
                console.warn("LIBRARY_CONTROLLER_OK")
            } catch (error) {
                console.warn("LIBRARY_CONTROLLER_FAIL", error)
            }
            Qt.quit()
        }
    }
}
'''

with tempfile.TemporaryDirectory(prefix="aster-library-") as tmp:
    base = Path(tmp)
    runtime = base / "runtime"
    runtime.mkdir(mode=0o700)
    (base / "Modules").symlink_to(ROOT / "quickshell" / "Modules", target_is_directory=True)
    (base / "shell.qml").write_text(QML)
    env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
               QT_QUICK_BACKEND="software")
    result = subprocess.run(["quickshell", "--path", str(base)], env=env,
                            capture_output=True, text=True, timeout=10)
    output = result.stdout + result.stderr
    if result.returncode or "LIBRARY_CONTROLLER_OK" not in output or any(
            error in output for error in ("LIBRARY_CONTROLLER_FAIL", "TypeError:", "ReferenceError:",
                                          "Unable to assign", "Failed to load configuration")):
        raise SystemExit(output)
    print("Library controller OK")

#!/usr/bin/env python3
"""Exercise the action and controller routers with isolated QML stubs."""
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
QML = r'''
import QtQuick
import Quickshell
import "./Common" as Common
import "./Input" as Input

FloatingWindow {
    id: window
    implicitWidth: 640
    implicitHeight: 360
    Item {
        id: shell
        property string panel: ""
        property string section: ""
        property string status: ""
        property bool editorOpen: false
        property bool frameEditorOpen: false
        property bool librarySettingsOpen: false
        property bool libraryManagerOpen: false
        property bool gameOverlayOpen: false
        property bool lockPreviewOpen: false
        property bool editing: false
        property bool shelfFocused: false
        property bool padResizing: false
        property bool padMoving: false
        property string selectedId: "test"
        property string last: ""
        function openSystem(s) { panel="system"; section=s }
        function openStatus(s) { panel="status"; status=s || "" }
        function setEditing(v) { editing=v; panel="" }
        function setGameOverlay(v) { gameOverlayOpen=v }
        function openLibraryManager(s) { last=s }
        function openLibrarySettings() { last="librarySettings" }
        function notify(s) { last=s }
        function setMode(v) { last=v }
        function setTheme(v,m) { last=v }
        function applyPalette(v) {}
        function direction(x,y) { last=x + "," + y }
        function activate(id) { last=id }
        function startResize(id) {}
        function finishResize(v) {}
    }
    QtObject { id: target
        property bool assetEditorOpen: false
        property bool selected: true
        property var gamepadScope: null
        property string tab: ""
        function open(s) { shell.last=s }
        function gamepadPress(c) { shell.last=c }
        function gamepadMove(x,y) { shell.last=x + "," + y }
        function gamepadAccept() { shell.last="accept" }
        function favorite() { shell.last="favorite" }
        function editAssets() { shell.last="assets" }
        function navigate(c) { shell.last=c }
        function back() { shell.last="back" }
        function forceActiveFocus() {}
        function handleKey(key) { shell.last="system key"; return true }
    }
    QtObject { id: backend; property var catalog: []; property bool isolated: true
        function launchGame(g) { return "no game" }
    }
    QtObject { id: theme; property string mode: "dark" }
    QtObject { id: settings; property bool useWallpaperColors: false; property string backgroundUrl: "" }
    Common.ActionRouter {
        id: actions
        shell: shell; settings: settings; theme: theme; backend: backend
        targets: ({gridEditor:target, wallpaperPicker:target, window:window,
                   sleepLock:target, mediaPopup:target, launchProcess:target})
    }
    Common.ShellKeyboardRouter {
        id: keyboard
        shell: shell
        window: window
        targets: ({homeShelf:target, systemCenter:target, libraryView:target,
                   libraryManager:target, gridEditor:target})
    }
    Input.GamepadRouter {
        id: pad
        shell: shell
        targets: ({librarySettings:target, libraryManager:target, libraryView:target,
                   overlayPreview:target, lockPreview:target, systemCenter:target,
                   homeShelf:target, frameEditor:target, gridEditor:target, quickShade:target,
                   mediaPopup:target, historyView:target, notesPanel:target})
    }
    function check(value, label) {
        if (!value) { console.warn("ROUTER_FAIL", label); Qt.quit(); return false }
        return true
    }
    Timer {
        interval: 300; running: true
        onTriggered: {
            if (!check(keyboard.handleKey(Qt.Key_Right) && shell.last==="1,0","keyboard home")) return
            if (!check(keyboard.handleKey(Qt.Key_F9) && shell.gameOverlayOpen,"keyboard overlay")) return
            if (!check(keyboard.handleKey(Qt.Key_Escape) && !shell.gameOverlayOpen,"keyboard overlay back")) return
            shell.panel="system"
            if (!check(keyboard.handleKey(Qt.Key_Down) && shell.last==="system key","keyboard system")) return
            shell.panel=""
            actions.open("audio")
            if (!check(shell.panel==="system" && shell.section==="audio","audio")) return
            actions.open("configure")
            if (!check(shell.editing && shell.editorOpen && target.tab==="element","configure")) return
            shell.editorOpen=false; shell.editing=false; shell.panel="library"
            if (!check(keyboard.handleKey(Qt.Key_Escape) && shell.panel==="library" && shell.last==="back","keyboard library detail back")) return
            pad.press("BTN_DPAD_DOWN")
            if (!check(shell.last==="0,1","library move")) return
            pad.press("BTN_SOUTH")
            if (!check(shell.last==="accept","library accept")) return
            pad.press("BTN_WEST")
            if (!check(shell.last==="favorite","library favorite")) return
            pad.press("BTN_EAST")
            if (!check(shell.last==="back","library back")) return
            shell.panel="notes"
            pad.press("BTN_SOUTH")
            if (!check(shell.last==="BTN_SOUTH","notes input")) return
            shell.panel=""
            pad.press("BTN_SOUTH")
            if (!check(shell.last==="test","home accept")) return
            shell.gameOverlayOpen=true
            pad.press("BTN_EAST")
            if (!check(shell.last==="BTN_EAST","overlay priority")) return
            console.warn("ROUTER_SMOKE_OK")
            Qt.quit()
        }
    }
}
'''


def main():
    with tempfile.TemporaryDirectory(prefix="aster-router-") as tmp:
        base = Path(tmp)
        runtime = base / "runtime"
        runtime.mkdir(mode=0o700)
        (base / "Common").symlink_to(ROOT / "quickshell/Common", target_is_directory=True)
        (base / "Input").symlink_to(ROOT / "quickshell/Services/Input", target_is_directory=True)
        (base / "GamepadFocus.js").symlink_to(ROOT / "quickshell/Services/GamepadFocus.js")
        (base / "Services").symlink_to(ROOT / "quickshell/Services", target_is_directory=True)
        (base / "shell.qml").write_text(QML.replace("ROOT", str(ROOT)))
        env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
                   QT_QUICK_BACKEND="software", XDG_STATE_HOME=str(base / "state"))
        try:
            result = subprocess.run(["quickshell", "--path", str(base)], env=env,
                                    capture_output=True, text=True, timeout=8)
        except subprocess.TimeoutExpired as error:
            raise SystemExit(f"Router smoke timed out: {error.stdout!r} {error.stderr!r}")
        output = result.stdout + result.stderr
        if "ROUTER_SMOKE_OK" not in output or any(x in output for x in
                ("TypeError:", "ReferenceError:", "ROUTER_FAIL", "Failed to load configuration")):
            raise SystemExit(f"exit {result.returncode}: {output}")
        print("Action and gamepad routers OK")


if __name__ == "__main__":
    main()

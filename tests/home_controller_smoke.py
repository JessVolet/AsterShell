#!/usr/bin/env python3
"""Exercise home layout persistence and mode changes without a user profile."""
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
QML = r'''
import QtQuick
import Quickshell
import "./Modules/Home" as Home

FloatingWindow {
    implicitWidth: 640
    implicitHeight: 360
    QtObject { id: prefs; property string layoutJson: "" }
    QtObject { id: data; property var catalog: [{type:"clock", size:[1,1]}] }
    QtObject { id: editor; property string errorText: "" }
    QtObject {
        id: shell
        property string selectedId: "library"
        property string panel: ""
        property bool editorOpen: false
        property bool editing: true
        property bool padMoving: false
        property real cellW: 100
        property real cellH: 100
        property real gap: 8
        property int resizeW: 1
        property int resizeH: 1
        property real homePanX: 0
        property real homePanY: 0
        property int viewColumns: 4
        property int viewRows: 3
        property bool resizing: false
        function notify(message) { console.warn("HOME_NOTICE", message) }
    }
    Home.HomeController { id: home; shell: shell; settings: prefs; systemData: data; editor: editor }
    Home.HomeNavigation { id: navigation; shell: shell; home: home }
    Home.HomeEditController {
        id: editing
        shell: shell; home: home; boardWidth: 400; boardHeight: 300
    }
    Timer {
        interval: 250; running: true
        onTriggered: {
            home.loadLayout()
            let count = home.widgets.length
            navigation.goPage(1, 0)
            if (home.homeState.pageX !== 1) {
                console.warn("HOME_CONTROLLER_FAIL", "page navigation")
                Qt.quit()
                return
            }
            navigation.goPage(-1, 0)
            home.setHomeMode("infinite")
            navigation.pan(5, 0, true)
            if (shell.homePanX !== 5) {
                console.warn("HOME_CONTROLLER_FAIL", "infinite pan")
                Qt.quit()
                return
            }
            if (!home.infiniteHome || !home.addHomeItem("clock", null) ||
                home.widgets.length !== count+1 || !prefs.layoutJson.length) {
                console.warn("HOME_CONTROLLER_FAIL", home.infiniteHome, home.widgets.length, editor.errorText)
                Qt.quit()
                return
            }
            editing.startResize(shell.selectedId)
            if (!editing.resizing) {
                console.warn("HOME_CONTROLLER_FAIL", "resize")
                Qt.quit()
                return
            }
            editing.finishResize(true)
            editing.beginDrag(shell.selectedId, 0, 0, 0, 0)
            editing.updateDrag(120, 120)
            editing.endDrag(true)
            if (editing.resizing || editing.dragId !== "" || editing.previewValid) {
                console.warn("HOME_CONTROLLER_FAIL", "cancel edit")
                Qt.quit()
                return
            }
            const id = shell.selectedId
            shell.homePanX = 0
            shell.homePanY = 0
            editing.beginDrag(id, 0, 0, 0, 0)
            editing.updateDrag(12 * 108, 12 * 108)
            editing.endDrag(false)
            let item = home.widget(id)
            if (!item || item.x !== 12 || item.y !== 12) {
                console.warn("HOME_CONTROLLER_FAIL", "commit drag")
                Qt.quit()
                return
            }
            editing.startResize(id)
            editing.updateResize(14 * 108, 14 * 108)
            editing.finishResize(false)
            home.loadLayout()
            item = home.widget(id)
            if (!item || item.x !== 12 || item.y !== 12 || item.w !== 2 || item.h !== 2) {
                console.warn("HOME_CONTROLLER_FAIL", "persist resize")
                Qt.quit()
                return
            }
            home.loadLayout()
            if (!home.infiniteHome || home.widgets.length !== count+1) {
                console.warn("HOME_CONTROLLER_FAIL", "restore")
                Qt.quit()
                return
            }
            console.warn("HOME_CONTROLLER_OK")
            Qt.quit()
        }
    }
}
'''

with tempfile.TemporaryDirectory(prefix="aster-home-") as tmp:
    base = Path(tmp)
    runtime = base / "runtime"
    runtime.mkdir(mode=0o700)
    for directory in ("Modules", "Services", "Widgets", "DCommon", "Motion", "Common"):
        (base / directory).symlink_to(ROOT / "quickshell" / directory, target_is_directory=True)
    (base / "shell.qml").write_text(QML)
    env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
               QT_QUICK_BACKEND="software")
    result = subprocess.run(["quickshell", "--path", str(base)], env=env,
                            capture_output=True, text=True, timeout=10)
    output = result.stdout + result.stderr
    if result.returncode or "HOME_CONTROLLER_OK" not in output or any(
            error in output for error in ("HOME_CONTROLLER_FAIL", "TypeError:", "ReferenceError:",
                                          "Unable to assign", "Failed to load configuration")):
        raise SystemExit(output)
    print("Home controller OK")

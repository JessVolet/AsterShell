#!/usr/bin/env python3
"""Exercise system routes with an isolated, in-memory Dconsole backend."""
import os
import shutil
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]

QML = r'''
import QtQuick
import Quickshell
import qs.DCommon.Widgets as Dux
import "./Modules/SystemCenter" as Men
import "./Services/Theme" as Sys
import "./Services/Dconsole" as Dcon
FloatingWindow {
    implicitWidth: 1280; implicitHeight: 720
    Sys.Theme { id: palette }
    QtObject {
        id: prefs
        property bool reduceMotion: true
        property int uiScalePercent: 100
        property string unlockMode: "swipe"
        property string themeSeed: ""
        property string backgroundUrl: ""
        property bool useWallpaperColors: false
        property bool lockOnSleep: false
        property bool notificationServerEnabled: false
    }
    QtObject { id: frames; property var values: ({motionMs:250}) }
    QtObject {
        id: audio
        property bool audioAvailable: false
        property real volume: 0
        property bool muted: false
        property var audioSink: null
        function setVolume(v) {}
    }
    QtObject {
        id: backend
        property bool connected: true
        property int calls: 0
        signal responseReceived(string id, string action, var data, string error)
        signal eventReceived(string topic, var payload)
        function request(action, fields) {
            const id="test-"+(++calls)
            Qt.callLater(function() {
                backend.responseReceived(id,action,action==="vault.list" ? [] : {
                    gamepad:{},capture:{},ambient:{},supervisor:{},library:{},
                    discord:{},social:{},credentials:{},hooks:[]
                },"")
            })
            return id
        }
    }
    QtObject { id: mockSleepLock; property bool connected: false; property bool inhibited: false; property bool sleepAvailable: false }
    QtObject { id: mockUpdates; property bool busy: false; property string stateName: "idle"; property string message: ""; property bool rollbackAvailable: false }
    QtObject {
        id: hookBackend
        property bool connected: true
        property bool running: false
        property string runId: ""
        property int sequence: 0
        property bool validNames: true
        signal responseReceived(string id, string action, var data, string error)
        function request(action, fields) {
            const id="hook-"+(++sequence)
            if (action==="hooks.list") {
                Qt.callLater(function() {
                    hookBackend.responseReceived(id,action,[{name:"fixture",running:hookBackend.running,
                        interval_sec:60,heavy:false}],"")
                })
            } else {
                validNames=validNames && fields.name==="fixture"
                if (action==="hooks.run") {
                    running=true
                    runId=id
                } else if (action==="hooks.cancel") {
                    running=false
                    Qt.callLater(function() {
                        hookBackend.responseReceived(id,action,{},"")
                        hookBackend.responseReceived(hookBackend.runId,"hooks.run",{},"cancelada")
                    })
                }
            }
            return id
        }
    }
    Men.DconsoleHooks {
        id: hooksPage
        width: 800; height: 600; visible: false
        theme: palette; backend: hookBackend
    }
    Timer {
        interval: 150; running: true; repeat: true
        property int step: 0
        onTriggered: {
            if (step===0 && hooksPage.hooks.length) {
                hooksPage.command("fixture",false)
                if (!hooksPage.pending("fixture")) { console.warn("HOOKS_FAIL"); Qt.quit(); return }
                step=1
            } else if (step===1) {
                hooksPage.command("fixture",true)
                step=2
            } else if (step===2 && !hooksPage.pending("fixture") && !hookBackend.running) {
                if (!hookBackend.validNames) { console.warn("HOOKS_FAIL"); Qt.quit(); return }
                console.warn("HOOKS_SMOKE_OK")
                running=false
            }
        }
    }
    Men.SystemCenter {
        id: center
        anchors.fill: parent
        theme: palette; backend: backend; systemData: audio
        preferences: prefs; framePreferences: frames; sleepLock: mockSleepLock; updates: mockUpdates
    }
    QtObject {
        id: field
        property string result: ""
        function applyVirtualText(value) { result=value }
    }
    Men.ControllerKeyboard { id: keyboard; anchors.fill: parent; theme: palette }
    Men.LabeledField { id: normalField; width: 300; theme: palette; label: "Texto"; text: "inicial" }
    Men.LabeledField { id: secretField; width: 300; theme: palette; label: "Clave"; echoMode: TextInput.Password }
    Men.CalendarPage { id: calendarPage; width: 540; height: 520; theme: palette }
    Timer {
        interval: 180; running: true; repeat: true
        property int index: 0
        property var routes: ["general","appearance","display","controls","audio","network","power","library","vault",
            "dc:ambient","dc:supervisor","dc:gamepad","dc:capture","dc:library","dc:discord",
            "dc:social","dc:credentials","dc:hooks"]
        onTriggered: {
            if (index < routes.length) {
                center.open(routes[index]); index++
            } else if (index===routes.length) {
                center.open("dc:ambient"); index++
            } else {
                if (normalField.text !== "inicial") { console.warn("FIELD_FAIL"); Qt.quit(); return }
                normalField.text="actualizado"
                secretField.text="secreto"
                calendarPage.selectDay(new Date(2026, 11, 26))
                if (calendarPage.selected.getDate() !== 26 || secretField.text !== "secreto") {
                    console.warn("CALENDAR_FAIL"); Qt.quit(); return
                }
                center.activePage.update("idle_timeout_secs","42")
                center.navigate("audio",true)
                if (!center.confirming) { console.warn("MISSING_LEAVE_GUARD"); Qt.quit(); return }
                center.discardAndLeave()
                if (center.route!=="audio") { console.warn("BAD_LEAVE_ROUTE"); Qt.quit(); return }
                center.gamepadPress("BTN_DPAD_RIGHT")
                center.gamepadPress("BTN_EAST")
                keyboard.open(field,"abc",true)
                keyboard.press(0,0)
                keyboard.press(3,4)
                if (field.result==="abcq" && keyboard.value==="")
                    console.warn("SYSTEM_CENTER_SMOKE_OK",backend.calls)
                running=false
                Qt.quit()
            }
        }
    }
}
'''

def main():
    with tempfile.TemporaryDirectory(prefix="aster-system-") as tmp:
        base = Path(tmp)
        runtime = base / "runtime"
        runtime.mkdir(mode=0o700)
        bin_dir = base / "bin"
        bin_dir.mkdir()
        for name in ("nmcli", "busctl"):
            path = bin_dir / name
            path.write_text("#!/bin/sh\nexit 1\n")
            path.chmod(0o755)
        shutil.copytree(ROOT / "quickshell/DCommon", base / "DCommon")
        for directory in ("Modules", "Services", "Widgets", "Motion", "Common"):
            (base / directory).symlink_to(ROOT / "quickshell" / directory, target_is_directory=True)
        (base / "shell.qml").write_text(QML.replace("ROOT", str(ROOT)))
        env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), XDG_STATE_HOME=str(base / "state"),
                   XDG_CONFIG_HOME=str(base / "config"), QT_QPA_PLATFORM="offscreen",
                   QT_QUICK_BACKEND="software", PATH=str(bin_dir)+":"+os.environ["PATH"],
                   DBUS_SYSTEM_BUS_ADDRESS="unix:path="+str(base / "no-system-bus"),
                   DBUS_SESSION_BUS_ADDRESS="unix:path="+str(base / "no-session-bus"))
        proc = subprocess.Popen(["quickshell", "--path", str(base)], env=env,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        try:
            output, _ = proc.communicate(timeout=8)
        except subprocess.TimeoutExpired:
            proc.terminate()
            output, _ = proc.communicate(timeout=5)
        errors = [line for line in output.splitlines() if any(s in line for s in
                  ("TypeError:", "ReferenceError:", "Unable to assign", "Binding loop", "Failed to load configuration"))]
        if "SYSTEM_CENTER_SMOKE_OK" not in output or "HOOKS_SMOKE_OK" not in output or "HOOKS_FAIL" in output or errors:
            raise SystemExit(output)
        print("System center routes OK")

if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Exercise system routes with an isolated, in-memory Dconsole backend."""
import os
import shutil
import json
import socket
import threading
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
import "./Services/Input" as Input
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
        property bool focusWallpaper: false
        property bool aquaEnabled: false
        property bool hapticsEnabled: false
        property bool gamepadDebug: false
        property bool clockTwelveHour: false
        property bool clockSeconds: false
        property bool brightnessOsdEnabled: true
        property bool profileOsdEnabled: true
        property bool doNotDisturb: false
        property string islandActivitiesJson: "[]"
        property string notificationRulesJson: "{}"
        property bool volumeOsdEnabled: true
        property int volumeOsdDurationMs: 1800
        property int hapticsIntensity: 50
        property bool audioReactive: false
    }
    QtObject {
        id: frames
        property var values: ({motionMs:250,glassOpacity:60,blurRadius:32,frameRadius:40,
            notchRadius:28,tabWidth:520,panelWidth:588,frameMaterial:"glass",tileMaterial:"solid",tileOpacity:88,
            shellFrameTone:"default",shellFrameOpacity:0,frameTone:"default",cardTone:"default",elementTones:{},
            cardBackgroundEnabled:true,cardXray:true,tileXray:false,frameOpacity:100,frameBlurRadius:0,tileBlurRadius:16})
        function setValue(key,value) {
            const next=Object.assign({},values)
            next[key]=value
            values=next
        }
        function swapMaterials() {
            const next=Object.assign({},values)
            next.frameMaterial=values.tileMaterial
            next.tileMaterial=values.frameMaterial
            values=next
        }
        function setElementTone(type,role) {
            const next=Object.assign({},values)
            next.elementTones=Object.assign({},values.elementTones)
            next.elementTones[type]=role
            values=next
        }
        function resetSurfaces() {}
    }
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
        property string socketPath: Quickshell.env("ASTER_SMOKE_SOCKET")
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
        id: hoverTarget
        property bool activeFocus: false
        function focusFromPointer() { activeFocus=true }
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
    Men.ControllerRemapPage {
        id: remapFixture
        width: 800; height: 600; visible: false
        theme: palette; backend: backend
    }
    Input.ControllerTestCapture { id: captureFixture; backend: backend }
    Timer {
        interval: 400; running: true
        onTriggered: {
            remapFixture.loaded = true
            remapFixture.buttons = [{from:"BTN_NORTH",to:"BTN_WEST"}]
            remapFixture.axes = [{from:"ABS_Y",invert:true,deadzone:0.2}]
            remapFixture.sourceButton = "BTN_SOUTH"
            remapFixture.assign("BTN_EAST")
            remapFixture.updateAxis("ABS_X","deadzone",0.15)
            if (remapFixture.targetFor("BTN_SOUTH") !== "BTN_EAST" ||
                    remapFixture.targetFor("BTN_NORTH") !== "BTN_WEST" ||
                    remapFixture.axisRule("ABS_Y").deadzone !== 0.2 ||
                    remapFixture.axisRule("ABS_X").deadzone !== 0.15 || !remapFixture.hasUnsaved)
                console.warn("REMAP_FAIL")
            else console.warn("REMAP_SMOKE_OK")
        }
    }
    Timer {
        interval: 100; running: true; repeat: true
        property int step: 0
        onTriggered: {
            if (step === 0 && remapFixture.hasUnsaved) {
                remapFixture.deviceId = "pad-1"
                remapFixture.startPreview()
                step = 1
            } else if (step === 1 && remapFixture.previewReady) {
                remapFixture.closePreview()
                step = 2
            } else if (step === 2) {
                remapFixture.startPreview()
                step = 3
            } else if (step === 3 && remapFixture.previewReady) {
                remapFixture.confirmPreview()
                step = 4
            } else if (step === 4 && !remapFixture.dirty && !remapFixture.previewOpen) {
                console.warn("REMAP_IPC_OK")
                captureFixture.start()
                step = 5
            } else if (step === 5 && captureFixture.acknowledged) {
                captureFixture.stop()
                console.warn("CAPTURE_IPC_OK")
                running = false
            }
        }
    }
    Timer {
        interval: 180; running: true; repeat: true
        property int index: 0
        property var routes: ["general","appearance","appearance:surfaces","display","accessibility","datetime","security",
            "controls","devices","profiles","remap","haptics","shortcuts","audio","media","network","bluetooth","power","hardware","osd","island","notifications","library","romSources","integrations","vault","sessionTools",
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
                center.previewSection("audio",hoverTarget)
                if (center.route!=="dc:ambient" || center.confirming) {
                    console.warn("HOVER_GUARD_FAIL"); Qt.quit(); return
                }
                center.navigate("audio",true)
                if (!center.confirming) { console.warn("MISSING_LEAVE_GUARD"); Qt.quit(); return }
                center.discardAndLeave()
                if (center.route!=="audio") { console.warn("BAD_LEAVE_ROUTE"); Qt.quit(); return }
                center.focusSection("display")
                if (center.route!=="display") {
                    console.warn("FOCUS_NAV_FAIL",center.route); Qt.quit(); return
                }
                center.previewSection("appearance",hoverTarget)
                if (center.route!=="appearance") {
                    console.warn("HOVER_NAV_FAIL"); Qt.quit(); return
                }
                center.searchQuery="energia"
                if (center.navEntries.length!==1 || center.navEntries[0].id!=="power") {
                    console.warn("SETTINGS_SEARCH_FAIL"); Qt.quit(); return
                }
                center.searchQuery=""
                center.navigate("dc:gamepad",false)
                if (!center.navEntries.some(function(entry) { return entry.id==="dc:gamepad" })) {
                    console.warn("SETTINGS_SUBNAV_FAIL"); Qt.quit(); return
                }
                center.navigate("audio",false)
                center.gamepadPress("BTN_DPAD_RIGHT")
                center.move(-1,0)
                if (center.zone!=="content") { console.warn("CONTENT_LEFT_EXIT_FAIL"); Qt.quit(); return }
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

def serve_remap(server, actions, stopped):
    server.settimeout(0.2)
    while not stopped.is_set():
        try:
            connection, _ = server.accept()
        except socket.timeout:
            continue
        except OSError:
            return
        with connection:
            connection.settimeout(3)
            try:
                with connection.makefile("rb") as stream:
                    for line in stream:
                        request = json.loads(line)
                        actions.append(request["action"])
                        response = {"v": 1, "type": "response", "id": request["id"], "ok": True}
                        connection.sendall((json.dumps(response) + "\n").encode())
            except (OSError, ValueError):
                pass


def main():
    with tempfile.TemporaryDirectory(prefix="aster-system-") as tmp:
        base = Path(tmp)
        runtime = base / "runtime"
        runtime.mkdir(mode=0o700)
        bin_dir = base / "bin"
        bin_dir.mkdir()
        for name in ("nmcli", "busctl", "bluetoothctl"):
            path = bin_dir / name
            path.write_text("#!/bin/sh\nexit 1\n")
            path.chmod(0o755)
        shutil.copytree(ROOT / "quickshell/DCommon", base / "DCommon")
        (base / "theme").mkdir()
        shutil.copyfile(ROOT / "quickshell/theme/active.json", base / "theme/active.json")
        for directory in ("Modules", "Services", "Widgets", "Motion", "Common"):
            (base / directory).symlink_to(ROOT / "quickshell" / directory, target_is_directory=True)
        (base / "shell.qml").write_text(QML.replace("ROOT", str(ROOT)))
        server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        socket_path = str(base / "remap.sock")
        server.bind(socket_path)
        server.listen(4)
        actions = []
        stopped = threading.Event()
        worker = threading.Thread(target=serve_remap, args=(server, actions, stopped), daemon=True)
        worker.start()
        env = dict(os.environ, ASTER_SMOKE_SOCKET=socket_path, XDG_RUNTIME_DIR=str(runtime), XDG_STATE_HOME=str(base / "state"),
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
        stopped.set()
        server.close()
        worker.join(timeout=4)
        errors = [line for line in output.splitlines() if any(s in line for s in
                  ("TypeError:", "ReferenceError:", "Unable to assign", "Binding loop", "Failed to load configuration"))]
        if ("SYSTEM_CENTER_SMOKE_OK" not in output or "HOOKS_SMOKE_OK" not in output
                or "REMAP_SMOKE_OK" not in output or "REMAP_IPC_OK" not in output or "CAPTURE_IPC_OK" not in output
                or [a for a in actions if a != "overlay.active"] != ["preview_device_remap", "preview_device_remap", "set_device_remap"]
                or "overlay.active" not in actions
                or "_FAIL" in output or errors):
            raise SystemExit(f"{output}\nRemap IPC actions: {actions}")
        print("System center routes OK")

if __name__ == "__main__":
    main()

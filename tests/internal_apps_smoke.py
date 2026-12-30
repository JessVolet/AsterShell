#!/usr/bin/env python3
"""Load and unload the trusted app host with an isolated Quickshell scene."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
QML = r'''
import QtQuick
import Quickshell
import "./Modules" as Apps
import "./Services/Theme" as Theme
import "./Services/dux" as Dux
import "./Services/System" as System
import "./Widgets" as Widgets
import "./Services/GamepadFocus.js" as Pad

FloatingWindow {
    implicitWidth: 1100; implicitHeight: 700
    Theme.Theme { id: palette }
    Item {
        id: state
        anchors.fill: parent
        property string contentPanel: "recent"
        property real contentProgress: 1
        property var clockService: clock
        property string panel: contentPanel
        function forceActiveFocus() {}
        property string lastAction: ""
        property var lastPayload: null
        function openAction(action, payload) { lastAction=action; lastPayload=payload }
        function openHosted(action) { contentPanel=action }
        function addHomeItem(type, options) { lastAction=type; lastPayload=options; return true }
        function notify(message) {}
        function closeHostedApp() { contentPanel="" }
    }
    QtObject { id: prefs; property bool reduceMotion: true; property bool ready: true; property string clockAlarmsJson: "[]"; property string softwareReviewsJson: "{}" }
    System.ClockService { id: clock; preferences: prefs }
    QtObject {
        id: backend
        property bool connected: true
        property bool isolated: false
        property var recentSessions: []
        property string recentError: ""
        signal connectedChangedDummy()
        signal completed(string action, var data, string error)
        function request(action, params) { return "" }
        property var fakeOperations: []
        property int starts: 0
        property int cancels: 0
        function call(method, params, callback) {
            let result={}
            if (method === "software.status")
                result={flatpak:true,atomic:{available:true,booted:"test"},operations:fakeOperations}
            else if (method === "software.atomic-check")
                result={available:true,summary:"test deployment"}
            else if (method === "apps.list")
                result={items:[{id:"org.example.Launch",name:"Launch",flatpakId:"org.example.Launch",scope:"user"}]}
            else if (method === "software.catalog")
                result={items:params.mode === "search" ? [{id:"org.example.Game",name:"Game",remote:"flathub",installation:"user"}] : params.mode === "installed" ? [{id:"org.example.Launch",name:"Launch",remote:"flathub",installation:"user"}] : []}
            else if (method === "software.details")
                result={summary:"Game summary",description:"Game description",screenshots:[]}
            else if (method === "software.start") {
                starts++
                fakeOperations=[{id:"test-op",kind:"install",state:"running",cancellable:true}]
                result=fakeOperations[0]
            } else if (method === "software.cancel") {
                cancels++
                fakeOperations=[{id:"test-op",kind:"install",state:"unknown",cancellable:false}]
                result={cancelling:true}
            } else if (method === "software.operations") result={operations:fakeOperations}
            Qt.callLater(function() { callback(result) })
        }
    }
    Dux.SoftwareService {
        id: software
        backend: backend
    }
    Widgets.SoftwareActivityPill {
        id: pill
        theme: palette
        software: software
        reduceMotion: true
    }
    Apps.InternalAppHost {
        id: host
        anchors.fill: parent
        shellRoot: state
        theme: palette
        backend: backend
        software: software
        preferences: prefs
    }
    Timer {
        interval: 400; running: true; repeat: true
        property int step: 0
        onTriggered: {
            if (step === 0) {
                if (!host.app) { console.error("APPS_FAIL recent"); Qt.quit(); return }
                state.contentPanel="software"
            } else if (step === 1) {
                if (!host.app || typeof host.app.gamepadPress !== "function") {
                    console.error("APPS_FAIL software"); Qt.quit(); return
                }
                host.app.gamepadPress("BTN_DPAD_DOWN")
                host.app.gamepadPress("BTN_TR")
                if (host.app.section !== 1) { console.error("APPS_FAIL bumper"); Qt.quit(); return }
                if (!host.app.frameFooterHints.some(function(h) { return h.key === "X" && h.label === "Buscar" })) {
                    console.error("APPS_FAIL installed footer"); Qt.quit(); return
                }
                if (host.app.frameTabs.length !== 4) { console.error("APPS_FAIL tabs"); Qt.quit(); return }
                host.app.frameSelectTab(2)
            } else if (step === 2) {
                if (host.app.section !== 2) { console.error("APPS_FAIL tabs"); Qt.quit(); return }
                host.app.gamepadPress("BTN_TR")
                if (host.app.section !== 3) {
                    console.error("APPS_FAIL downloads"); Qt.quit(); return
                }
                host.app.applyVirtualText("Game")
            } else if (step === 3) {
                if (software.items.length !== 1) { console.error("APPS_FAIL catalog"); Qt.quit(); return }
                host.app.openEntry(software.items[0])
            } else if (step === 4) {
                if (!host.app.details || host.app.details.summary !== "Game summary") {
                    console.error("APPS_FAIL details"); Qt.quit(); return
                }
                const primary=Pad.targets(host.app).find(function(t) { return t.label === "Instalar" })
                let viewport=primary ? primary.parent : null
                while (viewport && typeof viewport.revealFocusItem !== "function") viewport=viewport.parent
                if (!viewport) { console.error("APPS_FAIL detail viewport"); Qt.quit(); return }
                viewport.contentY=100
                host.app.detailReading=true
                Pad.focus(primary)
                if (viewport.contentY !== 0 || host.app.detailReading) {
                    console.error("APPS_FAIL detail reveal"); Qt.quit(); return
                }
                if (!host.app.frameFooterHints.some(function(h) { return h.key === "Y" && h.label === "Información" })) {
                    console.error("APPS_FAIL detail footer"); Qt.quit(); return
                }
                host.app.beginReview()
                host.app.reviewRating=4
                host.app.reviewDraft="Prueba local"
                host.app.saveReview()
                if (!host.app.localReview || host.app.localReview.rating !== 4) {
                    console.error("APPS_FAIL local review"); Qt.quit(); return
                }
                host.app.ask("install",host.app.selected)
                if (!host.app.frameFooterHints.some(function(h) { return h.key === "B" && h.label === "Cancelar" })) {
                    console.error("APPS_FAIL confirm footer"); Qt.quit(); return
                }
                host.app.gamepadPress("BTN_SOUTH")
            } else if (step === 5) {
                if (backend.starts !== 1 || !software.busy || !pill.showing) { console.error("APPS_FAIL start"); Qt.quit(); return }
                software.cancelOperation("test-op")
            } else if (step === 6) {
                if (backend.cancels !== 1 || software.busy) { console.error("APPS_FAIL cancel"); Qt.quit(); return }
                software.requestActivity()
            } else if (step === 7) {
                if (host.app.section !== 3 || host.app.selected) { console.error("APPS_FAIL activity"); Qt.quit(); return }
                software.checkAtomic()
            } else if (step === 8) {
                if (!software.atomicCheck || !software.atomicCheck.available) { console.error("APPS_FAIL atomic"); Qt.quit(); return }
                state.contentPanel="clock"
            } else if (step === 9) {
                if (!host.app || typeof host.app.beginEdit !== "function" || !host.app.reduceMotion) {
                    console.error("APPS_FAIL clock"); Qt.quit(); return
                }
                state.contentPanel="applications"
            } else if (step === 10) {
                if (!host.app || host.app.entries.length < 7) { console.error("APPS_FAIL launcher entries"); Qt.quit(); return }
                const first=host.app.cursorTile
                if (!first) { console.error("APPS_FAIL launcher cursor"); Qt.quit(); return }
                host.app.gamepadPress("BTN_DPAD_RIGHT")
                if (!host.app.cursorTile || host.app.cursorTile === first) { console.error("APPS_FAIL launcher cursor move"); Qt.quit(); return }
                const second=host.app.cursorTile
                host.app.gamepadPress("BTN_DPAD_RIGHT")
                const third=host.app.cursorTile
                host.app.gamepadPress("BTN_DPAD_LEFT")
                if (!third || third === second || host.app.cursorTile !== second) { console.error("APPS_FAIL launcher repeated movement"); Qt.quit(); return }
                host.app.gamepadPress("BTN_DPAD_DOWN")
                if (!host.app.cursorTile || host.app.cursorTile === second) { console.error("APPS_FAIL launcher vertical movement"); Qt.quit(); return }
                host.app.gamepadPress("BTN_NORTH")
                if (!host.app.selected) { console.error("APPS_FAIL launcher cursor options"); Qt.quit(); return }
                host.app.back()
                host.app.gamepadPress("BTN_TR")
                if (host.app.section !== 1) { console.error("APPS_FAIL launcher filter"); Qt.quit(); return }
                host.app.frameSelectTab(3)
                const entry=host.app.entries[0]
                if (!entry || !entry.package) { console.error("APPS_FAIL launcher package"); Qt.quit(); return }
                host.app.options(entry)
            } else if (step === 11) {
                if (!host.app.selected || !host.app.selected.package) { console.error("APPS_FAIL launcher options"); Qt.quit(); return }
                host.app.pinRequested(Object.assign({},host.app.selected,{iconUrl:""}))
                if (state.lastAction !== "application" || state.lastPayload.desktopId !== "org.example.Launch") { console.error("APPS_FAIL pin"); Qt.quit(); return }
                host.app.storeRequested(host.app.selected.package)
                if (state.contentPanel !== "software") { console.error("APPS_FAIL store"); Qt.quit(); return }
                state.contentPanel=""
            } else if (step === 12) {
                if (host.app) console.error("APPS_FAIL unload")
                else console.warn("APPS_SMOKE_OK")
                Qt.quit()
            } else {
                state.contentPanel=""
            }
            step++
        }
    }
}
'''

def main():
    with tempfile.TemporaryDirectory(prefix="aster-apps-") as tmp:
        base = Path(tmp)
        runtime = base / "runtime"
        runtime.mkdir(mode=0o700)
        shutil.copytree(ROOT / "quickshell/DCommon", base / "DCommon")
        (base / "theme").mkdir()
        shutil.copyfile(ROOT / "quickshell/theme/active.json", base / "theme/active.json")
        for name in ("Modules", "Services", "Widgets", "Motion", "Common"):
            (base / name).symlink_to(ROOT / "quickshell" / name, target_is_directory=True)
        (base / "shell.qml").write_text(QML)
        env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), XDG_STATE_HOME=str(base / "state"),
                   XDG_CONFIG_HOME=str(base / "config"), QT_QPA_PLATFORM="offscreen",
                   QT_QUICK_BACKEND="software", DBUS_SESSION_BUS_ADDRESS="unix:path="+str(base / "no-bus"))
        try:
            result = subprocess.run(["quickshell", "--path", str(base)], env=env, text=True,
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=12)
        except subprocess.TimeoutExpired as exc:
            raise SystemExit(f"App host timed out: {exc.stdout!r}") from exc
        output = result.stdout
        errors = ("TypeError:", "ReferenceError:", "Unable to assign", "Failed to load configuration",
                  "APPS_FAIL", "is not a type", "Cannot assign")
        if "APPS_SMOKE_OK" not in output or any(error in output for error in errors):
            raise SystemExit(output)
        print("Internal app host smoke OK")

if __name__ == "__main__":
    main()

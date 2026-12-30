pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

// Presentation is separate from logind's secure lock and sleep inhibitor.
Item {
    id: service
    visible: false
    required property var preferences
    property bool sleeping: false
    property bool isolated: false
    property real progress: 0
    property string phase: ""
    property string pendingAction: ""
    property bool sawSleep: false
    readonly property bool active: phase !== ""
    readonly property int duration: preferences.reduceMotion ? 0 : 320
    signal notice(string message)

    function startup() {
        if (preferences.reduceMotion || isolated || active) return
        phase="startup"
        progress=1
        reveal()
    }
    function request(action) {
        const commands={suspend:"suspend",reboot:"reboot",poweroff:"poweroff"}
        if (isolated || !commands[action]) { notice("Acción de energía deshabilitada."); return }
        if (active || powerCommand.running) return
        pendingAction=commands[action]
        sawSleep=false
        phase=action
        animation.stop()
        animation.to=1
        animation.start()
    }
    function reveal() {
        animation.stop()
        animation.to=0
        animation.start()
    }
    function covered() {
        if (pendingAction !== "") {
            powerCommand.command=["systemctl",pendingAction]
            pendingAction=""
            powerCommand.running=true
        }
    }
    onSleepingChanged: {
        if (phase !== "suspend") return
        if (sleeping) { sawSleep=true; fallback.stop() }
        else if (sawSleep) { fallback.stop(); reveal() }
    }
    NumberAnimation {
        id: animation
        target: service; property: "progress"
        duration: service.duration
        easing.type: Easing.InOutCubic
        onFinished: {
            if (to === 1) service.covered()
            else if (to === 0) { service.phase=""; service.sawSleep=false }
        }
    }
    Process {
        id: powerCommand
        onExited: function(code) {
            if (code !== 0) {
                service.notice("No se pudo ejecutar la acción de energía.")
                fallback.stop()
                service.reveal()
            } else if (!service.sawSleep) fallback.restart()
        }
    }
    // Restore the screen if the system accepted the request but did not transition.
    Timer {
        id: fallback
        interval: 10000
        onTriggered: if (service.active && !service.sleeping) service.reveal()
    }
    Component.onCompleted: Qt.callLater(startup)
}

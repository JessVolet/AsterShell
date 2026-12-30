pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import "StickNavigation.js" as Stick

Item {
    id: input
    visible: false
    required property var backend
    property bool active: false
    property bool axisNavigationEnabled: true
    property string stickCode: ""
    property double stickStarted: 0
    property var held: ({})
    property string repeatCode: ""
    property double repeatStarted: 0
    property double lastEvent: 0
    signal pressed(string code, bool repeat)
    signal buttonChanged(string code, bool down)

    function resetStick() {
        stickCode = ""
        stickTimer.stop()
    }
    function stickMotion(x, y) {
        if (!active || !axisNavigationEnabled) { resetStick(); return }
        // Physical directional buttons take precedence over the stick.
        if (Object.keys(held).some(code => code.indexOf("BTN_DPAD_") === 0)) {
            resetStick()
            return
        }
        const previous = stickCode ? stickCode.slice(9).toLowerCase() : null
        const direction = Stick.cardinalDirection(x, -y, previous)
        const code = direction ? "BTN_DPAD_" + direction.toUpperCase() : ""
        if (code === stickCode) return
        resetStick()
        if (!code) return
        lastEvent = Date.now()
        stickCode = code
        stickStarted = Date.now()
        pressed(code, false)
        stickTimer.interval = 320
        stickTimer.restart()
    }

    function change(code, down) {
        if (!active || !code) return
        lastEvent = Date.now()
        const next = Object.assign({}, held)
        if (!!next[code] === down) return
        if (down) next[code] = true
        else delete next[code]
        held = next
        buttonChanged(code, down)
        if (down) {
            pressed(code, false)
            if (code.indexOf("BTN_DPAD_") === 0) {
                resetStick()
                repeatCode = code
                repeatStarted = Date.now()
                repeatTimer.interval = 320
                repeatTimer.restart()
            }
        } else if (repeatCode === code) {
            repeatCode = ""
            repeatTimer.stop()
        }
    }
    onActiveChanged: {
        if (!active) {
            resetStick()
            held = ({})
            repeatCode = ""
            repeatTimer.stop()
        }
    }
    onAxisNavigationEnabledChanged: if (!axisNavigationEnabled) resetStick()
    Timer {
        id: stickTimer
        interval: 320
        onTriggered: {
            if (!input.active || !input.backend.connected || !input.axisNavigationEnabled || !input.stickCode) {
                input.resetStick()
                return
            }
            input.pressed(input.stickCode, true)
            interval = Date.now() - input.stickStarted > 1500 ? 65 : 95
            restart()
        }
    }
    Timer {
        id: repeatTimer
        interval: 320
        onTriggered: {
            if (!input.active || !input.held[input.repeatCode]) return
            // A disconnected backend must never leave a direction repeating indefinitely.
            if (Date.now()-input.lastEvent > 10000) {
                input.change(input.repeatCode, false)
                return
            }
            input.pressed(input.repeatCode, true)
            interval = Date.now()-input.repeatStarted > 1500 ? 65 : 95
            restart()
        }
    }
    Connections {
        target: input.backend
        function onConnectedChanged() { if (!input.backend.connected) input.resetStick() }
        function onEventReceived(topic, payload) {
            if (topic === "controller.status" && payload && (!payload.connected || !payload.grabbed))
                input.resetStick()
            if (input.active && topic === "controller.input" && payload &&
                    payload.type === "axis" && payload.stick === "left")
                input.stickMotion(payload.x, payload.y)
            if (input.active && topic === "controller.input" && payload && payload.type === "button")
                input.change(payload.code, !!payload.pressed)
        }
    }
    Process {
        running: input.active && !input.backend.connected &&
            Quickshell.env("ASTER_DISABLE_LOCAL_GAMEPAD") !== "1" &&
            (!input.backend.isolated || Quickshell.env("ASTER_NIRI_GRAB_GAMEPAD") === "1")
        command: [(Quickshell.env("VSHELL_EXECUTABLE") || ""),"helper","gamepad"]
        stdout: SplitParser {
            onRead: function(data) {
                if (input.active && !input.backend.connected) {
                    const line = data.trim()
                    input.change(line.startsWith("!") ? line.slice(1) : line, !line.startsWith("!"))
                }
            }
        }
    }
}

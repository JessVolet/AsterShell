pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/GamepadFocus.js" as Pad

Item {
    id: app
    required property var theme
    required property var backend
    required property var software
    signal closeRequested()
    function focusContent() { Qt.callLater(function() { if (app.visible) Pad.focus(Pad.targets(app)[0]) }) }
    function gamepadPress(code) {
        const d={BTN_DPAD_LEFT:[-1,0],BTN_DPAD_RIGHT:[1,0],BTN_DPAD_UP:[0,-1],BTN_DPAD_DOWN:[0,1]}[code]
        if (code === "BTN_EAST") closeRequested()
        else if (d) Pad.move(app,d[0],d[1])
        else if (code === "BTN_SOUTH") Pad.activate(app)
    }
    SessionHistory {
        anchors.fill: parent
        theme: app.theme
        backend: app.backend
        onCloseRequested: app.closeRequested()
    }
}

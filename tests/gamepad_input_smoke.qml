import QtQuick
import Quickshell
import "../quickshell/Services/Input" as Input

ShellRoot {
    id: test
    property int presses: 0
    property int repeats: 0
    property int releases: 0
    property string lastCode: ""
    QtObject {
        id: backend
        property bool connected: true
        signal eventReceived(string topic, var payload)
    }
    Input.GamepadInput {
        backend: backend
        active: true
        onPressed: function(code, repeat) {
            test.lastCode = code
            if (repeat) test.repeats++
            else test.presses++
        }
        onButtonChanged: function(code, down) { if (!down) test.releases++ }
    }
    Timer {
        interval: 50; running: true
        onTriggered: backend.eventReceived("controller.input", {type:"button",code:"BTN_DPAD_DOWN",pressed:true})
    }
    Timer {
        interval: 520; running: true
        onTriggered: backend.eventReceived("controller.input", {type:"button",code:"BTN_DPAD_DOWN",pressed:false})
    }
    Timer {
        interval: 550; running: true
        onTriggered: backend.eventReceived("controller.input", {type:"axis",stick:"left",x:0,y:-0.9})
    }
    Timer {
        interval: 650; running: true
        onTriggered: backend.eventReceived("controller.input", {type:"axis",stick:"left",x:0,y:0})
    }
    Timer {
        interval: 800; running: true
        onTriggered: {
            console.warn(test.presses === 2 && test.repeats > 0 && test.releases === 1 && test.lastCode === "BTN_DPAD_UP"
                ? "GAMEPAD_INPUT_OK" : "GAMEPAD_INPUT_FAIL "+test.presses+"/"+test.repeats+"/"+test.releases)
            Qt.quit()
        }
    }
}

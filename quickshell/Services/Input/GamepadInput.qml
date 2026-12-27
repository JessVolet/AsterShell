pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: input
    visible: false
    required property var backend
    property bool active: false
    signal pressed(string code)
    Connections {
        target: input.backend
        function onEventReceived(topic, payload) {
            if (input.active && topic === "controller.input" && payload &&
                    payload.type === "button" && payload.pressed)
                input.pressed(payload.code)
        }
    }
    // Dconsole owns input when connected. The fallback only reads accessible devices.
    Process {
        running: input.active && !input.backend.connected &&
            Quickshell.env("ASTER_DISABLE_LOCAL_GAMEPAD") !== "1" &&
            (!input.backend.isolated || Quickshell.env("ASTER_NIRI_GRAB_GAMEPAD") === "1")
        command: ["python3", "-B", decodeURIComponent(Qt.resolvedUrl("../gamepad_navigation.py").toString().replace(/^file:\/\//,""))]
        stdout: SplitParser {
            onRead: function(data) {
                if (input.active && !input.backend.connected) input.pressed(data.trim())
            }
        }
    }
}

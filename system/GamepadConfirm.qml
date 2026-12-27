import QtQuick
import Quickshell.Io

// Opens readable gamepad event devices only while the preview is active.
Item {
    id: input
    visible: false
    property bool active: false
    signal confirmed()
    Process {
        running: input.active
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("gamepad_a.py").toString().replace(/^file:\/\//,""))]
        stdout: SplitParser {
            onRead: function(data) {
                if (input.active && data.trim() === "a") input.confirmed()
            }
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io

// A separate IPC connection owns the temporary capture. Closing it releases
// the request even if the settings page is destroyed.
Item {
    id: capture
    visible: false
    required property var backend
    property bool requested: false
    property bool acknowledged: false
    property string errorText: ""
    readonly property bool allowed: !!backend && backend.connected && !backend.isolated
        && !backend.session && !backend.activeGame

    function start() {
        if (!allowed || requested) return
        errorText = ""
        requested = true
        expiry.restart()
    }
    function stop() {
        requested = false
        acknowledged = false
        expiry.stop()
    }
    onAllowedChanged: if (!allowed && requested) stop()
    Timer {
        id: expiry
        interval: 20000
        onTriggered: capture.stop()
    }
    Loader {
        active: capture.requested
        sourceComponent: Component {
            Socket {
                id: testSocket
                path: capture.backend.socketPath
                Component.onCompleted: connected = true
                onConnectedChanged: {
                    if (connected) {
                        write(JSON.stringify({v:1, id:"capture", type:"command",
                            action:"overlay.active", active:true}) + "\n")
                    } else if (capture.requested) {
                        capture.errorText = "Se perdió la conexión de prueba."
                        capture.stop()
                    }
                }
                parser: SplitParser {
                    onRead: function(line) {
                        let response
                        try { response = JSON.parse(line) } catch (error) { return }
                        if (response.id !== "capture" || response.type !== "response") return
                        if (!response.ok) {
                            capture.errorText = response.error || "Dconsole no pudo capturar el mando."
                            capture.stop()
                        } else capture.acknowledged = true
                    }
                }
                Component.onDestruction: {
                    if (connected) write(JSON.stringify({v:1, id:"release", type:"command",
                        action:"overlay.active", active:false}) + "\n")
                }
            }
        }
    }
}

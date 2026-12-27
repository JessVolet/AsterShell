pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

// Read controller events only. The lock never requests catalog or session data.
Item {
    id: client
    visible: false
    readonly property bool connected: socket.connected
    property string socketPath: Quickshell.env("ASTER_DCONSOLE_SOCKET") ||
        (Quickshell.env("XDG_RUNTIME_DIR") ? Quickshell.env("XDG_RUNTIME_DIR") + "/dconsole.sock" : "")
    signal eventReceived(string topic, var payload)
    Socket {
        id: socket
        path: client.socketPath
        parser: SplitParser {
            onRead: function(line) {
                try {
                    const message = JSON.parse(line)
                    if (message.v === 1 && message.type === "event" && message.topic === "controller.input")
                        client.eventReceived(message.topic, message.data)
                } catch (ignored) {}
            }
        }
    }
    Process {
        id: probe
        command: ["test", "-S", client.socketPath]
        onExited: function(code) { if (code === 0 && !client.connected) socket.connected = true }
    }
    function probeSocket() {
        if (socketPath && !connected && !probe.running) probe.running = true
    }
    Component.onCompleted: probeSocket()
    Timer {
        interval: 10000
        repeat: true
        running: !client.connected && !!client.socketPath
        onTriggered: client.probeSocket()
    }
}

import QtQuick
import Quickshell.Io

Item {
    id: network
    visible: false
    property bool active: false
    property string wifiState: "unknown"
    property string errorText: ""
    readonly property bool busy: reader.running || writer.running
    function refresh() {
        if (active && !reader.running && !writer.running) reader.running = true
    }
    function setWifi(enabled) {
        if (busy || wifiState === "unknown") return
        errorText = ""
        writer.command = ["nmcli","radio","wifi",enabled ? "on" : "off"]
        writer.running = true
    }
    onActiveChanged: if (active) refresh()
    Process {
        id: reader
        command: ["nmcli","-t","radio","wifi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const state = text.trim()
                network.wifiState = state === "enabled" || state === "disabled" ? state : "unknown"
            }
        }
    }
    Process {
        id: writer
        stderr: StdioCollector {
            onStreamFinished: if (text.trim()) network.errorText = text.trim()
        }
        onRunningChanged: if (!running && network.active) Qt.callLater(network.refresh)
    }
    Timer { interval: 15000; repeat: true; running: network.active; onTriggered: network.refresh() }
}

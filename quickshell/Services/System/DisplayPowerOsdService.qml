import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: service
    visible: false
    required property var preferences
    property bool suppressed: false
    property bool showing: false
    property real level: 0
    property bool muted: false
    property string kind: ""
    property string label: ""
    readonly property string executable: Quickshell.env("VSHELL_EXECUTABLE") || ""
    function acceptEvent(event) {
        if (suppressed || !event) return
        if (event.kind === "brightness" && preferences.brightnessOsdEnabled) {
            kind = "brightness"
            label = "Brillo"
            level = Math.max(0, Math.min(1, Number(event.level) || 0))
        } else if (event.kind === "profile" && preferences.profileOsdEnabled) {
            kind = "profile"
            label = "Perfil de energía"
            const names = {"power-saver":"Ahorro", "balanced":"Equilibrado", "performance":"Rendimiento"}
            profileText = names[event.name] || String(event.name)
            level = 0
        } else return
        showing = true
        hide.restart()
    }
    property string profileText: ""
    onSuppressedChanged: if (suppressed) showing = false
    Process {
        command: [service.executable, "helper", "watch-display-power"]
        running: !!service.executable && (service.preferences.brightnessOsdEnabled || service.preferences.profileOsdEnabled)
        stdout: SplitParser {
            onRead: function(line) {
                try { service.acceptEvent(JSON.parse(line)) } catch (_) {}
            }
        }
    }
    Timer {
        id: hide
        interval: Math.max(500, service.preferences.volumeOsdDurationMs)
        onTriggered: service.showing = false
    }
}

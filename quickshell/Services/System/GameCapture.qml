pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io

Item {
    id: capture
    visible: false
    required property var backend
    property bool isolated: false
    property string captureDirectory: ""
    property bool pending: false
    signal notice(string message)

    // Wait for the overlay to disappear before requesting the screenshot.
    function request() { delay.restart() }

    Timer {
        id: delay
        interval: 500
        onTriggered: {
            if (capture.isolated) {
                if (!capture.backend.connected) {
                    capture.notice("Dconsole no está conectado.")
                    return
                }
                capture.pending = true
                capture.backend.request("compositor.state")
            } else capture.backend.request("capture.screenshot")
        }
    }
    Process {
        id: screenshot
        stderr: StdioCollector {
            onStreamFinished: if (text.trim()) console.warn("Aster: captura niri:", text.trim())
        }
        onExited: function(exitCode) {
            capture.notice(exitCode === 0 ? "Captura guardada en la sesión de prueba" : "No se pudo guardar la captura")
        }
    }
    Connections {
        target: capture.backend
        function onCompleted(action, data, error) {
            if (action === "capture.screenshot")
                capture.notice(error || "Captura guardada")
            if (action !== "compositor.state" || !capture.pending) return
            capture.pending = false
            const game = !error && data && data.windows
                ? data.windows.find(function(w) { return w.is_active_game && w.id }) : null
            if (!game) {
                capture.notice(error || "No hay una ventana de juego registrada para capturar.")
                return
            }
            if (!capture.captureDirectory || screenshot.running || !/^[0-9]+$/.test(String(game.id))) return
            screenshot.command = ["niri", "msg", "action", "screenshot-window",
                "--id", String(game.id), "--path", capture.captureDirectory + "/capture-" + Date.now() + ".png"]
            screenshot.running = true
        }
    }
}

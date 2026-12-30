pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    required property var theme
    spacing: 10
    readonly property string executable: Quickshell.env("VSHELL_EXECUTABLE") || ""
    property var devices: []
    property string message: ""
    property string pendingDevice: ""
    property int pendingLevel: 0
    function refresh() { if (executable && !reader.running && !writer.running) reader.running = true }
    function setLevel(name, level) {
        pendingDevice = name
        pendingLevel = Math.max(0, Math.min(100, Math.round(level)))
        if (!writer.running) writer.running = true
    }
    Component.onCompleted: refresh()
    Process {
        id: reader
        command: [page.executable, "helper", "brightness-info"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.devices = JSON.parse(text) || [] }
                catch (_) { page.message = "No se pudo consultar la retroiluminación." }
            }
        }
        onExited: function(code) {
            if (code !== 0) page.message = "No se pudo consultar la retroiluminación."
        }
    }
    Process {
        id: writer
        command: [page.executable, "helper", "brightness-set", page.pendingDevice, String(page.pendingLevel)]
        onExited: function(code) {
            page.message = code === 0 ? "" : "logind no permitió cambiar el brillo. Comprueba la sesión y sus permisos."
            Qt.callLater(page.refresh)
        }
    }
    Text {
        width: parent.width
        text: "Brillo de pantalla"
        color: page.theme.colors.on_surface
        font.pixelSize: 20
        font.weight: Font.DemiBold
    }
    Text {
        width: parent.width
        visible: !page.devices.length || !!page.message
        text: page.message || (!page.executable ? "Proveedor no disponible." : "No se detectó retroiluminación compatible.")
        color: page.theme.colors.on_surface_variant
        wrapMode: Text.WordWrap
    }
    Repeater {
        model: page.devices
        delegate: NumberControl {
            required property var modelData
            theme: page.theme
            label: modelData.name + " · %"
            value: Math.round(100 * modelData.current / modelData.maximum)
            minimum: 0
            maximum: 100
            step: 5
            enabled: !writer.running
            onValueRequested: function(value) { page.setLevel(modelData.name, value) }
        }
    }
}

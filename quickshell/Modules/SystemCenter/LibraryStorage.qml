pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    required property var theme
    property var backend: null
    property string requestId: ""
    property var paths: []
    property var report: []
    property string message: ""
    readonly property string executable: Quickshell.env("VSHELL_EXECUTABLE") || ""
    spacing: 10
    function refresh() {
        if (backend && backend.connected && !requestId && !probe.running)
            requestId = backend.request("library.get_rom_dirs")
    }
    Component.onCompleted: refresh()
    Connections {
        target: page.backend
        function onConnectedChanged() {
            page.requestId = ""
            if (page.backend.connected) page.refresh()
            else { page.report = []; page.message = "Dconsole no está conectado." }
        }
        function onResponseReceived(id, action, data, error) {
            if (id !== page.requestId) return
            page.requestId = ""
            if (error) { page.message = error; return }
            page.paths = (Array.isArray(data) ? data : []).map(function(item) { return String(item.path || "") })
                .filter(function(path) { return path.startsWith("/") })
            if (!page.executable) { page.message = "Proveedor de almacenamiento no disponible."; return }
            if (!page.paths.length) { page.report = []; page.message = "No hay rutas de biblioteca configuradas."; return }
            page.message = ""
            probe.running = true
        }
    }
    Process {
        id: probe
        command: [page.executable, "helper", "storage-paths"].concat(page.paths)
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.report = JSON.parse(text) || [] }
                catch (_) { page.message = "No se pudo interpretar el espacio disponible." }
            }
        }
        onExited: function(code) { if (code !== 0) page.message = "No se pudo consultar el almacenamiento." }
    }
    Text {
        text: "Almacenamiento de la biblioteca"
        color: page.theme.colors.on_surface
        font.pixelSize: 20
        font.weight: Font.DemiBold
    }
    Text {
        width: parent.width
        visible: !!page.message || !page.backend || !page.backend.connected
        text: page.message || "Dconsole no está conectado."
        color: page.theme.colors.on_surface_variant
        wrapMode: Text.WordWrap
    }
    Repeater {
        model: page.report
        delegate: SettingAction {
            required property var modelData
            theme: page.theme
            label: modelData.path
            description: modelData.error || ((modelData.availableBytes / 1073741824).toFixed(1) + " GiB libres · " + (modelData.mount || "Volumen"))
            enabled: false
        }
    }
    SettingAction {
        theme: page.theme
        label: "Actualizar espacio de la biblioteca"
        enabled: !!page.backend && page.backend.connected && !page.requestId && !probe.running
        onTriggered: page.refresh()
    }
}

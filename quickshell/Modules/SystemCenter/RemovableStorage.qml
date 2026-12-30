pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    required property var theme
    readonly property string executable: Quickshell.env("VSHELL_EXECUTABLE") || ""
    property var devices: []
    property string selected: ""
    property string operation: ""
    property string message: ""
    spacing: 10
    function refresh() {
        if (executable && !reader.running && !writer.running) reader.running = true
    }
    function choose(device) {
        selected = device.name
        operation = device.mountpoints && device.mountpoints.length ? "unmount" : "mount"
    }
    function apply() {
        if (!selected || !operation || writer.running) return
        writer.command = [executable, "helper", "removable-action", operation, selected]
        selected = ""; operation = ""
        writer.running = true
    }
    onVisibleChanged: if (visible) refresh()
    Component.onCompleted: if (visible) refresh()
    Process {
        id: reader
        command: [page.executable, "helper", "removable-list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.devices = JSON.parse(text) || [] }
                catch (_) { page.message = "No se pudo interpretar el inventario." }
            }
        }
        onExited: function(code) { if (code !== 0) page.message = "lsblk no está disponible." }
    }
    Process {
        id: writer
        onExited: function(code) {
            page.message = code === 0 ? "Operación completada." : "UDisks no permitió completar la operación."
            Qt.callLater(page.refresh)
        }
    }
    Text {
        text: "Volúmenes extraíbles"
        color: page.theme.colors.on_surface
        font.pixelSize: 20
        font.weight: Font.DemiBold
    }
    Text {
        width: parent.width
        visible: !page.devices.length || !!page.message
        text: page.message || "No se detectaron volúmenes extraíbles compatibles."
        color: page.theme.colors.on_surface_variant
        wrapMode: Text.WordWrap
    }
    Repeater {
        model: page.devices
        delegate: SettingAction {
            required property var modelData
            theme: page.theme
            label: modelData.name
            description: modelData.mountpoints && modelData.mountpoints.length
                ? modelData.mountpoints.join(" · ") : "Sin montar"
            enabled: !!page.executable && !writer.running && !page.selected &&
                (!modelData.mountpoints || !modelData.mountpoints.length || modelData.mountpoints.every(function(m) {
                    return m && (m.startsWith("/run/media/") || m.startsWith("/media/"))
                }))
            onTriggered: page.choose(modelData)
        }
    }
    SettingAction {
        theme: page.theme
        visible: !!page.selected
        label: "Confirmar " + (page.operation === "mount" ? "montaje" : "desmontaje")
        description: page.selected
        onTriggered: page.apply()
    }
    SettingAction {
        theme: page.theme
        visible: !!page.selected
        label: "Cancelar"
        onTriggered: { page.selected = ""; page.operation = "" }
    }
    SettingAction {
        theme: page.theme
        label: "Actualizar volúmenes"
        enabled: !!page.executable && !reader.running && !writer.running
        onTriggered: page.refresh()
    }
}

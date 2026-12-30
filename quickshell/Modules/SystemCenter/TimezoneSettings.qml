pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io

Column {
    id: page
    required property var theme
    signal textEntryRequested(var field, string value, bool secret)
    spacing: 10
    property string zone: ""
    property string ntp: ""
    property var zones: []
    property string filter: ""
    property string message: ""
    property string candidate: ""
    function refresh() {
        if (!status.running && !writer.running) status.running = true
        if (!list.running && !zones.length) list.running = true
    }
    function applyZone() {
        if (!candidate || zones.indexOf(candidate) < 0 || writer.running) return
        writer.command = ["timedatectl", "set-timezone", candidate]
        writer.running = true
        candidate = ""
    }
    onVisibleChanged: if (visible) refresh()
    Component.onCompleted: if (visible) refresh()
    Process {
        id: status
        command: ["timedatectl", "show", "--property=Timezone", "--property=NTP"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                for (const line of lines) {
                    if (line.startsWith("Timezone=")) page.zone = line.slice(9)
                    if (line.startsWith("NTP=")) page.ntp = line.slice(4)
                }
            }
        }
        onExited: function(code) { if (code !== 0) page.message = "timedatectl no está disponible." }
    }
    Process {
        id: list
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: page.zones = text.trim().split("\n").filter(function(s) { return !!s })
        }
    }
    Process {
        id: writer
        onExited: function(code) {
            page.message = code === 0 ? "Cambio aplicado." : "El sistema rechazó el cambio. Comprueba los permisos de la sesión."
            Qt.callLater(page.refresh)
        }
    }
    Text {
        text: "Zona horaria del sistema"
        color: page.theme.colors.on_surface
        font.pixelSize: 20
        font.weight: Font.DemiBold
    }
    Text {
        width: parent.width
        text: page.zone ? page.zone + " · Sincronización automática " + (page.ntp === "yes" ? "activada" : "desactivada")
            : "Zona horaria no disponible."
        color: page.theme.colors.on_surface_variant
        wrapMode: Text.WordWrap
    }
    SettingAction {
        theme: page.theme
        label: "Buscar zona horaria"
        description: page.filter || "Escribe una ciudad o región."
        onTriggered: page.textEntryRequested(searchValue, searchValue.text, false)
    }
    TextInput {
        id: searchValue
        visible: false
        text: page.filter
        onTextChanged: page.filter = text
        function applyVirtualText(value) { text = value }
    }
    Text {
        width: parent.width
        visible: !!page.message
        text: page.message
        color: page.theme.colors.on_surface_variant
        wrapMode: Text.WordWrap
    }
    SettingAction {
        theme: page.theme
        visible: !!page.candidate
        label: "Confirmar zona " + page.candidate
        description: "Se cambiará la zona horaria para todo el sistema."
        enabled: !writer.running
        onTriggered: page.applyZone()
    }
    SettingAction {
        theme: page.theme
        visible: !!page.candidate
        label: "Cancelar cambio"
        onTriggered: page.candidate = ""
    }
    Repeater {
        model: page.filter.trim().length >= 2 ? page.zones.filter(function(zone) {
            return zone.toLowerCase().includes(page.filter.trim().toLowerCase())
        }).slice(0, 30) : []
        delegate: SettingAction {
            required property string modelData
            theme: page.theme
            label: modelData
            checked: page.zone === modelData
            enabled: !writer.running && !checked
            onTriggered: page.candidate = modelData
        }
    }
}

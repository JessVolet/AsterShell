pragma ComponentBehavior: Bound
import QtQuick
import "../components"

Item {
    id: overlay
    required property var theme
    required property string kind
    required property real progress
    required property real originX
    required property real originY
    required property string timeText
    required property string dateText
    required property string batteryText
    required property string notesText
    required property string seed
    property int statusTab: 0
    property real tabOffset: 0
    onKindChanged: if (kind === "status") statusTab = 0
    onStatusTabChanged: { tabOffset = 16; tabMotion.restart() }
    NumberAnimation { id: tabMotion; target: overlay; property: "tabOffset"; to: 0; duration: 180; easing.type: Easing.OutCubic }
    signal closeRequested()
    signal lockPreviewRequested()
    property string unlockMode: "swipe"
    signal unlockModeRequested(string mode)
    signal frameRequested()
    signal librarySettingsRequested()
    signal editRequested()
    signal resetRequested()
    signal fullscreenRequested()
    property bool hasBackground: false
    property string appearance: "dark"
    signal modeRequested(string mode)
    signal backgroundRequested()
    signal backgroundClearRequested()
    signal wallpaperColorsRequested()
    signal themeRequested(string seed, string mode)
    signal notesEdited(string value)

    visible: kind !== ""
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(overlay.theme.colors.scrim, (overlay.kind === "status" ? 0.05 : 0.32) * overlay.progress)
        MouseArea { anchors.fill: parent; onClicked: overlay.closeRequested() }
    }
    MorphFrame {
        id: frame
        theme: overlay.theme
        progress: overlay.progress
        sourceRect: Qt.rect(overlay.originX-32, overlay.originY-28, 64, 56)
        destinationSize: Qt.size(620, overlay.kind === "layout" ? 408 : overlay.kind === "notes" || overlay.kind === "settings" ? 350 : 280)
        MouseArea { anchors.fill: parent }
        property var labels: ({
            library:"Biblioteca", settings:"Ajustes", clock:"Reloj", battery:"Energía",
            recent:"Recientes", connections:"Conexiones", audio:"Audio", notes:"Notas", layout:"Diseño"
        })
        Text {
            x: 28; y: 23
            text: overlay.kind === "status" ? "Estado rápido" : (frame.labels[overlay.kind] || "")
            color: overlay.theme.colors.on_surface
            font.pixelSize: 30; font.weight: Font.DemiBold
        }
        Text {
            x: 29; y: 76; width: parent.width-58
            visible: overlay.kind !== "notes" && overlay.kind !== "status"
            color: overlay.theme.colors.on_surface_variant
            font.pixelSize: 19; wrapMode: Text.WordWrap
            text: {
                switch (overlay.kind) {
                case "library": return "Tu biblioteca está vacía. La conexión con un catálogo de juegos está pendiente."
                case "settings": return "Preferencias de la shell."
                case "clock": return overlay.timeText + "  ·  " + overlay.dateText
                case "battery": return overlay.batteryText
                case "recent": return "Todavía no hay actividad reciente."
                case "connections": return "La integración de red y Bluetooth está pendiente."
                case "audio": return "La integración de audio está pendiente."
                case "layout": return "Colores dinámicos y distribución de inicio."
                default: return ""
                }
            }
        }
        Row {
            x: 28; y: 76; spacing: 8
            visible: overlay.kind === "status"
            ActionChip { theme: overlay.theme; label: "Energía"; checked: overlay.statusTab === 0; onTriggered: overlay.statusTab = 0 }
            ActionChip { theme: overlay.theme; label: "Reloj"; checked: overlay.statusTab === 1; onTriggered: overlay.statusTab = 1 }
        }
        Item {
            x: 28; y: 135; width: parent.width-56; height: 64
            clip: true
            visible: overlay.kind === "status"
            Text {
                x: overlay.tabOffset; width: parent.width
                text: overlay.statusTab === 0 ? overlay.batteryText : overlay.timeText + "  ·  " + overlay.dateText
                color: overlay.theme.colors.on_surface
                font.pixelSize: 22; font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
            }
        }
        Column {
            x: 29; y: 125; spacing: 12
            visible: overlay.kind === "layout"
            Text { text: "Apariencia"; color: overlay.theme.colors.on_surface; font.pixelSize: 17; font.weight: Font.DemiBold }
            Row {
                spacing: 8
                ActionChip { theme: overlay.theme; label: "AMOLED"; checked: overlay.appearance === "amoled"; onTriggered: overlay.modeRequested("amoled") }
                ActionChip { theme: overlay.theme; label: "Oscuro"; checked: overlay.appearance === "dark"; onTriggered: overlay.modeRequested("dark") }
                ActionChip { theme: overlay.theme; label: "Claro"; checked: overlay.appearance === "light"; onTriggered: overlay.modeRequested("light") }
            }
            Row {
                spacing: 8
                Repeater {
                    model: overlay.theme.presets
                    delegate: ActionChip {
                        required property var modelData
                        theme: overlay.theme; label: modelData.label; checked: overlay.seed === modelData.seed
                        onTriggered: overlay.themeRequested(modelData.seed,overlay.theme.mode)
                    }
                }
            }
        }
        Row {
            x: 29; y: 270; spacing: 8
            visible: overlay.kind === "layout"
            ActionChip { theme: overlay.theme; label: "Elegir fondo"; onTriggered: overlay.backgroundRequested() }
            ActionChip { theme: overlay.theme; label: "Colores del fondo"; visible: overlay.hasBackground; onTriggered: overlay.wallpaperColorsRequested() }
            ActionChip { theme: overlay.theme; label: "Quitar fondo"; visible: overlay.hasBackground; onTriggered: overlay.backgroundClearRequested() }
        }
        Rectangle {
            visible: overlay.kind === "notes"
            x: 28; y: 78; width: parent.width-56; height: 195
            radius: 16; color: overlay.theme.colors.surface_container_high
            TextEdit {
                id: noteInput
                anchors.fill: parent; anchors.margins: 14
                color: overlay.theme.colors.on_surface
                font.pixelSize: 18; wrapMode: TextEdit.Wrap
                text: overlay.notesText
                onTextChanged: if (activeFocus && overlay.kind === "notes") overlay.notesEdited(text)
            }
        }
        ActionChip {
            x: 29; y: 124
            theme: overlay.theme; label: "Vista de bloqueo"
            visible: overlay.kind === "settings"
            onTriggered: overlay.lockPreviewRequested()
        }
        Row {
            x: 29; y: 185; spacing: 8
            visible: overlay.kind === "settings"
            Text {
                text: "Desbloqueo"; color: overlay.theme.colors.on_surface
                font.pixelSize: 16; font.weight: Font.DemiBold
                anchors.verticalCenter: parent.verticalCenter
            }
            ActionChip {
                theme: overlay.theme; label: "Deslizar"; checked: overlay.unlockMode === "swipe"
                onTriggered: overlay.unlockModeRequested("swipe")
            }
            ActionChip {
                theme: overlay.theme; label: "Botones"; checked: overlay.unlockMode === "buttons"
                onTriggered: overlay.unlockModeRequested("buttons")
            }
        }
        ActionChip {
            x: 29; y: 239
            theme: overlay.theme; label: "Arte de la biblioteca"
            visible: overlay.kind === "settings"
            onTriggered: overlay.librarySettingsRequested()
        }
        Row {
            x: 28; anchors.bottom: parent.bottom; anchors.bottomMargin: 22; spacing: 8
            ActionChip {
                theme: overlay.theme
                label: "Editar inicio"
                visible: overlay.kind === "settings" || overlay.kind === "layout"
                onTriggered: overlay.editRequested()
            }
            ActionChip {
                theme: overlay.theme
                label: "Frame"
                visible: overlay.kind === "layout" || overlay.kind === "settings"
                onTriggered: overlay.frameRequested()
            }
            ActionChip {
                theme: overlay.theme
                label: "Pantalla completa"
                visible: overlay.kind === "settings"
                onTriggered: overlay.fullscreenRequested()
            }
            ActionChip {
                theme: overlay.theme
                label: "Restaurar"
                visible: overlay.kind === "settings"
                onTriggered: overlay.resetRequested()
            }
            ActionChip { theme: overlay.theme; label: "Cerrar"; onTriggered: overlay.closeRequested() }
        }
    }
}

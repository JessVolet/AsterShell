pragma ComponentBehavior: Bound
import QtQuick
import "."

Item {
    id: panel
    required property var theme
    required property var ink
    required property var services
    required property var network
    required property int notificationCount
    signal closeRequested()
    width: 370; height: 274
    MouseArea { anchors.fill: parent }
    Text {
        x: 20; y: 16; text: "Ajustes rápidos"
        color: panel.ink.text; font.pixelSize: 22; font.weight: Font.DemiBold
    }
    Text {
        anchors.right: parent.right; anchors.rightMargin: 20; y: 20
        text: panel.notificationCount+" avisos"; color: panel.ink.secondary; font.pixelSize: 14
    }
    Row {
        x: 20; y: 56; spacing: 10
        Repeater {
            model: [
                {id:"wifi",label:"Wi-Fi",icon:"connections"},
                {id:"sound",label:"Sonido",icon:"audio"}
            ]
            delegate: QuickTile {
                id: tile
                required property var modelData
                readonly property bool wifi: modelData.id === "wifi"
                readonly property bool selectedState: wifi ? panel.network.wifiState === "enabled"
                    : panel.services.audioAvailable && !panel.services.muted
                width: 160; height: 52; compact: true
                ink: panel.ink; icon: modelData.icon; label: modelData.label
                selected: selectedState
                available: wifi ? !panel.network.busy && panel.network.wifiState !== "unknown" : panel.services.audioAvailable
                detail: wifi ? (panel.network.wifiState === "unknown" ? "No disponible" : selectedState ? "Activado" : "Apagado")
                    : (!panel.services.audioAvailable ? "No disponible" : selectedState ? "Activo" : "Silencio")
                onTriggered: {
                    if (tile.wifi) panel.network.setWifi(!tile.selectedState)
                    else if (panel.services.audioAvailable) panel.services.audioSink.audio.muted = !panel.services.muted
                }
            }
        }
    }
    Text {
        x: 20; y: 116; width: parent.width-40
        text: panel.network.errorText || (panel.network.wifiState === "unknown"
              ? "Wi-Fi no disponible · requiere NetworkManager" : panel.services.batteryText)
        color: panel.ink.secondary; font.pixelSize: 13; elide: Text.ElideRight
    }
    Text {
        x: 20; y: 148; text: "Volumen"
        color: panel.ink.text; font.pixelSize: 17; font.weight: Font.DemiBold
    }
    TouchSlider {
        x: 12; y: 170; width: parent.width-66; height: 48
        theme: panel.theme; ink: panel.ink
        value: panel.services.muted ? 0 : panel.services.volume
        available: panel.services.audioAvailable
        opacity: available ? 1 : 0.5
        onChanged: function(value) { panel.services.setVolume(value) }
    }
    Text {
        anchors.right: parent.right; anchors.rightMargin: 16; y: 183
        text: panel.services.audioAvailable ? Math.round((panel.services.muted ? 0 : panel.services.volume)*100)+"%" : "—"
        color: panel.ink.secondary; font.pixelSize: 15
    }
    Text {
        x: 20; y: 236; text: "Toca fuera para cerrar"
        color: panel.ink.secondary; font.pixelSize: 13
    }
}

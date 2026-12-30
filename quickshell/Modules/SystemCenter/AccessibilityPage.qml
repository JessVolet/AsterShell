pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: page
    required property var theme
    required property var preferences
    property int effectiveScale: 100

    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        anchors.margins: 24
        contentWidth: width
        contentHeight: body.implicitHeight + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        reduceMotion: page.preferences.reduceMotion
        Column {
            id: body
            width: scroll.width
            spacing: 14
            Text {
                width: parent.width
                text: "Accesibilidad"
                color: page.theme.colors.on_surface
                font.pixelSize: 30
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                text: "Ajusta la interfaz para leer y navegar cómodamente."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 16
                wrapMode: Text.WordWrap
            }
            Text {
                text: "Tamaño de interfaz"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
            NumberControl {
                theme: page.theme
                label: "Escala %"
                value: page.preferences.uiScalePercent
                minimum: 80
                maximum: 140
                step: 5
                onValueRequested: function(value) { page.preferences.uiScalePercent = value }
            }
            Text {
                width: parent.width
                text: "Escala efectiva: " + page.effectiveScale + " %"
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }
            SettingToggle {
                theme: page.theme
                label: "Movimiento reducido"
                description: "Reduce los desplazamientos y animaciones de la interfaz."
                checked: page.preferences.reduceMotion
                onToggled: function(value) { page.preferences.reduceMotion = value }
            }
        }
    }
}

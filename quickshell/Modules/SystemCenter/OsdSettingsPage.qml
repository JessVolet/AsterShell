pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: page
    required property var theme
    required property var preferences
    readonly property int durationMinimumMs: 500
    readonly property int durationMaximumMs: 5000
    readonly property int durationStepMs: 100

    function formatDuration(ms) {
        const tenths = Math.round(Math.max(durationMinimumMs, Math.min(durationMaximumMs, ms)) / 100)
        return Math.floor(tenths / 10) + "," + (tenths % 10) + " s"
    }

    SettingsFlickable {
        id: scroll
        reduceMotion: page.preferences.reduceMotion
        anchors.fill: parent
        anchors.margins: 24
        contentWidth: width
        contentHeight: body.implicitHeight + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            width: scroll.width
            spacing: 14
            Text {
                width: parent.width
                text: "Indicadores en pantalla"
                color: page.theme.colors.on_surface
                font.pixelSize: 30
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                text: "Muestra un aviso breve al cambiar el volumen o silenciar la salida. El indicador no captura el mando ni el teclado."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 16
                wrapMode: Text.WordWrap
            }
            SettingToggle {
                theme: page.theme
                label: "Mostrar indicador de volumen"
                description: "Aparece al modificar el volumen o el silencio desde cualquier control."
                checked: page.preferences.volumeOsdEnabled
                onToggled: function(value) { page.preferences.volumeOsdEnabled = value }
            }
            Text {
                width: parent.width
                visible: !page.preferences.volumeOsdEnabled
                text: "El indicador está desactivado; los cambios de volumen siguen funcionando con normalidad."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }
            SettingToggle {
                theme: page.theme
                label: "Mostrar indicador de brillo"
                description: "Aparece cuando cambia la retroiluminación del dispositivo."
                checked: page.preferences.brightnessOsdEnabled
                onToggled: function(value) { page.preferences.brightnessOsdEnabled = value }
            }
            SettingToggle {
                theme: page.theme
                label: "Mostrar indicador de energía"
                description: "Aparece cuando cambia el perfil de Power Profiles."
                checked: page.preferences.profileOsdEnabled
                onToggled: function(value) { page.preferences.profileOsdEnabled = value }
            }
            Text {
                text: "Duración"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
            NumberControl {
                theme: page.theme
                label: "Duración ms"
                value: page.preferences.volumeOsdDurationMs
                minimum: page.durationMinimumMs
                maximum: page.durationMaximumMs
                step: page.durationStepMs
                onValueRequested: function(value) {
                    page.preferences.volumeOsdDurationMs = Math.max(page.durationMinimumMs,
                        Math.min(page.durationMaximumMs, Math.round(value)))
                }
            }
            Text {
                width: parent.width
                text: "Tiempo visible: " + page.formatDuration(page.preferences.volumeOsdDurationMs)
                    + " · Rango de 0,5 s a 5 s."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }
        }
    }
}

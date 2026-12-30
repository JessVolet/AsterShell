pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../../Services/FrameSettings.js" as Settings

Column {
    id: root
    required property var theme
    required property var preferences
    spacing: 8

    Text {
        width: parent.width
        text: "Fondo del Frame"
        color: root.theme.colors.on_surface
        font.pixelSize: 20
        font.weight: Font.DemiBold
    }
    Text {
        width: parent.width
        text: "El wallpaper se dibuja sobre una base opaca. Estos ajustes afectan al fondo general."
        color: root.theme.colors.on_surface_variant
        font.pixelSize: 15
        wrapMode: Text.WordWrap
    }
    Repeater {
        model: [
            {key:"frameOpacity", label:"Opacidad del wallpaper", unit:"%"},
            {key:"frameBlurRadius", label:"Desenfoque del fondo", unit:"px"}
        ]
        delegate: Column {
            id: row
            required property var modelData
            width: root.width
            readonly property real low: Settings.limits[modelData.key][0]
            readonly property real high: Settings.limits[modelData.key][1]
            readonly property real current: root.preferences.values[modelData.key]
            Text {
                text: row.modelData.label + "  ·  " + row.current + " " + row.modelData.unit
                color: root.theme.colors.on_surface
                font.pixelSize: 16
            }
            TouchSlider {
                width: parent.width
                theme: root.theme
                value: (row.current-row.low)/(row.high-row.low)
                Accessible.name: row.modelData.label
                onChanged: function(value) {
                    root.preferences.setValue(row.modelData.key,Math.round(row.low+value*(row.high-row.low)))
                }
            }
        }
    }
}

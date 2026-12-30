pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../../Services/FrameSettings.js" as Settings

Column {
    id: control
    required property var theme
    required property var preferences
    required property string title
    required property string description
    required property string toneKey
    required property color defaultColor
    property string materialKey: ""
    property string xrayKey: ""
    property var sliders: []
    spacing: 8
    Text {
        text: control.title
        color: control.theme.colors.on_surface
        font.pixelSize: 22; font.weight: Font.DemiBold
    }
    Text {
        width: parent.width; text: control.description
        color: control.theme.colors.on_surface_variant
        font.pixelSize: 15; wrapMode: Text.WordWrap
    }
    Row {
        width: parent.width; spacing: 8
        visible: control.materialKey.length > 0
        Repeater {
            model: [{id:"solid",label:"Sólido"},{id:"glass",label:"Vidrio"}]
            delegate: MaterialChoice {
                required property var modelData
                width: Math.max(1,(parent.width-8)/2)
                theme: control.theme; label: modelData.label; glass: modelData.id === "glass"
                selected: control.preferences.values[control.materialKey] === modelData.id
                onChosen: control.preferences.setValue(control.materialKey,modelData.id)
            }
        }
    }
    ActionChip {
        visible: control.xrayKey.length > 0 && control.preferences.values[control.materialKey] === "glass"
        theme: control.theme
        label: "Xray · mostrar wallpaper"
        checked: !!control.preferences.values[control.xrayKey]
        onTriggered: control.preferences.setValue(control.xrayKey,!control.preferences.values[control.xrayKey])
    }
    SurfaceTonePicker {
        width: parent.width
        theme: control.theme; defaultColor: control.defaultColor
        value: control.preferences.values[control.toneKey] || "default"
        onSelected: function(role) { control.preferences.setValue(control.toneKey,role) }
    }
    Repeater {
        model: control.sliders
        delegate: Column {
            id: row
            required property var modelData
            width: control.width
            visible: !modelData.glassOnly || control.preferences.values[control.materialKey] === "glass"
            readonly property real low: Settings.limits[modelData.key][0]
            readonly property real high: Settings.limits[modelData.key][1]
            readonly property real current: control.preferences.values[modelData.key]
            Text {
                text: row.modelData.label + "  ·  " + row.current + " " + row.modelData.unit
                color: control.theme.colors.on_surface; font.pixelSize: 16
            }
            TouchSlider {
                width: parent.width; theme: control.theme
                value: (row.current-row.low)/(row.high-row.low)
                Accessible.name: row.modelData.label
                onChanged: function(value) {
                    control.preferences.setValue(row.modelData.key,Math.round(row.low+value*(row.high-row.low)))
                }
            }
        }
    }
}

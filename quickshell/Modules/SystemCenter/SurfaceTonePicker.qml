pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"

Flow {
    id: picker
    required property var theme
    required property string value
    required property color defaultColor
    signal selected(string role)
    spacing: 6
    Repeater {
        model: [
            {id:"default",label:"Original"}, {id:"surface",label:"Superficie"},
            {id:"surface_container",label:"Tarjeta"}, {id:"primary_container",label:"Primario"},
            {id:"secondary_container",label:"Secundario"}, {id:"tertiary_container",label:"Terciario"}
        ]
        delegate: AsterColorSwatch {
            required property var modelData
            width: 84
            theme: picker.theme
            label: modelData.label
            sample: modelData.id === "default" ? picker.defaultColor : picker.theme.colors[modelData.id]
            checked: picker.value === modelData.id
            onTriggered: picker.selected(modelData.id)
        }
    }
}

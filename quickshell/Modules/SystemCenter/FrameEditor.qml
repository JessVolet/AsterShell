pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../../Services/FrameSettings.js" as Settings

Item {
    id: editor
    required property var theme
    required property var preferences
    signal closeRequested()
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(editor.theme.colors.scrim,0.55)
        MouseArea { anchors.fill: parent; onClicked: editor.closeRequested() }
    }
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(650,parent.width-48)
        height: Math.min(650,parent.height-48)
        radius: 30
        color: editor.theme.colors.surface_container
        border.color: editor.theme.colors.outline_variant
        MouseArea { anchors.fill: parent }
        Text {
            x: 24; y: 20; text: "Ajustes del frame"
            color: editor.theme.colors.on_surface; font.pixelSize: 27; font.weight: Font.DemiBold
        }
        ActionChip {
            theme: editor.theme; label: "Cerrar"
            anchors.right: parent.right; anchors.rightMargin: 22; y: 16
            onTriggered: editor.closeRequested()
        }
        Flickable {
            x: 24; y: 76; width: parent.width-48; height: parent.height-96
            contentWidth: width; contentHeight: controls.implicitHeight+16
            clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: controls
                width: parent.width; spacing: 8
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: "Los cambios se aplican en vivo y se guardan automáticamente."
                    color: editor.theme.colors.on_surface_variant; font.pixelSize: 16
                }
                Text {
                    text: "Widget adicional de la isla"
                    color: editor.theme.colors.on_surface; font.pixelSize: 16
                }
                Row {
                    spacing: 8
                    ActionChip {
                        theme: editor.theme; label: "Ninguno"
                        checked: editor.preferences.values.islandWidget === "none"
                        onTriggered: editor.preferences.setValue("islandWidget","none")
                    }
                    ActionChip {
                        theme: editor.theme; label: "Música"; icon: "audio"
                        checked: editor.preferences.values.islandWidget === "media"
                        onTriggered: editor.preferences.setValue("islandWidget","media")
                    }
                }
                GlassSettings {
                    width: parent.width
                    theme: editor.theme
                    preferences: editor.preferences
                }
                Repeater {
                    model: [
                        {key:"tabWidth",label:"Ancho de isla",unit:"px"},
                        {key:"panelWidth",label:"Ancho del panel",unit:"px"},
                        {key:"notchRadius",label:"Radio de muesca",unit:"px"},
                        {key:"frameRadius",label:"Radio de CardInicio",unit:"px"},
                        {key:"motionMs",label:"Duración del movimiento",unit:"ms"}
                    ]
                    delegate: Column {
                        id: row
                        required property var modelData
                        width: controls.width; spacing: 0
                        readonly property real low: Settings.limits[modelData.key][0]
                        readonly property real high: Settings.limits[modelData.key][1]
                        readonly property real current: editor.preferences.values[modelData.key]
                        Text {
                            text: row.modelData.label+"  ·  "+row.current+" "+row.modelData.unit
                            color: editor.theme.colors.on_surface; font.pixelSize: 16
                        }
                        TouchSlider {
                            width: parent.width; height: 42; implicitHeight: 42
                            theme: editor.theme; value: (row.current-row.low)/(row.high-row.low)
                            Accessible.name: row.modelData.label
                            onChanged: function(value) {
                                editor.preferences.setValue(row.modelData.key,Math.round(row.low+value*(row.high-row.low)))
                            }
                        }
                    }
                }
                ActionChip { theme: editor.theme; label: "Restaurar valores"; onTriggered: editor.preferences.reset() }
            }
        }
    }
}

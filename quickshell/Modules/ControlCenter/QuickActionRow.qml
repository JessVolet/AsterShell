pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import "../../Widgets"

Item {
    id: row
    required property var theme
    required property var model
    signal triggered(string id)
    signal focused(string key)
    Row {
        anchors.verticalCenter: parent.verticalCenter; spacing: 10
        Repeater {
            model: row.model
            delegate: Rectangle {
                id: action
                required property var modelData
                property string ccKey: "quick-"+modelData.id
                function ccActivate() { if (modelData.available) row.triggered(modelData.id) }
                width: 50; height: 50; radius: modelData.active ? 15 : 25
                color: modelData.active ? row.theme.colors.primary_container : row.theme.colors.surface_container_high
                opacity: modelData.available ? 1 : 0.5
                Accessible.name: modelData.label
                Accessible.role: Accessible.Button
                Controls.ToolTip.visible: hover.hovered
                Controls.ToolTip.text: modelData.label+(modelData.available ? "" : " · No disponible")
                HoverHandler { id: hover }
                Behavior on radius { enabled: !row.theme.reduceMotion; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                Glyph {
                    anchors.centerIn: parent; width: 24; height: 24
                    name: action.modelData.icon
                    tint: action.modelData.active ? row.theme.colors.on_primary_container : row.theme.colors.on_surface
                }
                MouseArea { anchors.fill: parent; enabled: action.modelData.available; onClicked: { row.focused(action.ccKey); action.ccActivate() } }
            }
        }
    }
}

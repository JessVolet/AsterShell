pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import "../../Widgets"

Item {
    id: row
    required property var theme
    property var apps: []
    property bool available: false
    signal focused(string key)
    signal openAll()
    signal appRequested(string id)
    readonly property int shown: Math.min(3,Math.max(0,Math.floor((width-150)/48)),apps.length)

    Text {
        id: label
        anchors.right: buttons.left; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
        width: Math.min(row.width >= 260 ? 140 : 90,implicitWidth)
        text: row.available ? "En segundo plano" : "Sin conexión"
        color: row.theme.colors.on_surface_variant
        font.pixelSize: 13; elide: Text.ElideRight
    }
    Row {
        id: buttons
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter; spacing: 4
        Repeater {
            model: row.shown
            delegate: Rectangle {
                id: appButton
                required property int index
                readonly property var app: row.apps[index]
                property string ccKey: "app-"+app.id
                function ccActivate() { row.appRequested(app.id) }
                width: 42; height: 42; radius: 15
                color: row.theme.colors.surface_container_high
                Accessible.role: Accessible.Button
                Accessible.name: app.title
                Image {
                    id: appIcon
                    anchors.centerIn: parent; width: 26; height: 26
                    source: appButton.app.icon || ""
                    fillMode: Image.PreserveAspectFit
                    visible: status === Image.Ready
                }
                Glyph {
                    anchors.centerIn: parent; width: 24; height: 24
                    name: "display"; tint: row.theme.colors.on_surface
                    visible: appIcon.status !== Image.Ready
                }
                Controls.ToolTip.visible: hover.hovered
                Controls.ToolTip.text: appButton.app.title
                HoverHandler { id: hover }
                MouseArea { anchors.fill: parent; onClicked: { row.focused(appButton.ccKey); appButton.ccActivate() } }
            }
        }
        Rectangle {
            id: more
            visible: row.available && row.apps.length > 0
            property string ccKey: "action-apps"
            function ccActivate() { row.openAll() }
            width: 42; height: 42; radius: 15
            color: row.theme.colors.surface_container_high
            Accessible.role: Accessible.Button
            Accessible.name: "Todas las ventanas"
            Text {
                anchors.centerIn: parent
                text: row.apps.length > row.shown ? "+"+(row.apps.length-row.shown) : "⋯"
                color: row.theme.colors.on_surface; font.pixelSize: 17
            }
            MouseArea { anchors.fill: parent; onClicked: { row.focused(more.ccKey); more.ccActivate() } }
        }
    }
}

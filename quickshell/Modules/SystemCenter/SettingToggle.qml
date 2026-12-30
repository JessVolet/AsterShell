pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"

FocusScope {
    id: row
    required property var theme
    required property string label
    property string description: ""
    property bool checked: false
    signal toggled(bool checked)
    readonly property bool gamepadFocusable: enabled
    function gamepadActivate() { if (enabled) toggled(!checked) }
    width: parent ? parent.width : 300
    implicitHeight: 68
    SettingsCardSurface {
        ownerTheme: row.theme
    }
    Rectangle {
        anchors.fill: parent; radius: 18
        color: "transparent"
        border.width: row.activeFocus ? 2 : 0
        border.color: row.theme.colors.primary
    }
    Column {
        x: 16; anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0,parent.width-toggle.width-40); spacing: 3
        Text {
            width: parent.width; text: row.label; elide: Text.ElideRight
            color: row.theme.colors.on_surface; font.pixelSize: 18; font.weight: Font.DemiBold
        }
        Text {
            width: parent.width; text: row.description; visible: text.length > 0
            elide: Text.ElideRight; color: row.theme.colors.on_surface_variant; font.pixelSize: 14
        }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: { row.forceActiveFocus(); row.gamepadActivate() }
    }
    AsterSwitch {
        id: toggle
        anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
        theme: row.theme; checked: row.checked; label: row.label
        activeFocusOnTab: false
        onToggled: function(value) { row.toggled(value) }
    }
    activeFocusOnTab: true
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            gamepadActivate(); event.accepted=true
        }
    }
}

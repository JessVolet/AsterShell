pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    id: row
    required property var theme
    required property string label
    property string description: ""
    property string trailing: "›"
    property bool checked: false
    readonly property bool gamepadFocusable: enabled
    signal triggered()
    function gamepadActivate() { if (enabled) triggered() }
    width: parent ? parent.width : 300
    height: Math.max(66,copy.implicitHeight+24)
    radius: 20
    color: checked ? theme.colors.primary_container : theme.colors.surface_container_high
    border.width: activeFocus ? 3 : 0
    border.color: theme.colors.primary
    opacity: enabled ? 1 : 0.5
    Column {
        id: copy
        x: 18; anchors.verticalCenter: parent.verticalCenter
        width: Math.max(1,parent.width-76); spacing: 3
        Text {
            width: parent.width; text: row.label
            color: row.checked ? row.theme.colors.on_primary_container : row.theme.colors.on_surface
            font.pixelSize: 18; font.weight: Font.DemiBold; wrapMode: Text.WordWrap
        }
        Text {
            width: parent.width; visible: !!text; text: row.description
            color: row.checked ? row.theme.colors.on_primary_container : row.theme.colors.on_surface_variant
            font.pixelSize: 14; wrapMode: Text.WordWrap
        }
    }
    Text {
        anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter
        text: row.trailing; font.pixelSize: 23
        color: row.checked ? row.theme.colors.on_primary_container : row.theme.colors.primary
    }
    MouseArea { anchors.fill: parent; enabled: row.enabled; onClicked: { row.forceActiveFocus(); row.triggered() } }
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            gamepadActivate(); event.accepted=true
        }
    }
}

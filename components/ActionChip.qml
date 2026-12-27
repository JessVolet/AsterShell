pragma ComponentBehavior: Bound
import QtQuick
import "../system/DesignTokens.js" as Design

Rectangle {
    id: chip
    required property var theme
    required property string label
    property string icon: ""
    property bool checked: false
    signal triggered()
    readonly property bool gamepadFocusable: true
    function gamepadActivate() { if (enabled) triggered() }
    activeFocusOnTab: true
    Accessible.name: label
    Accessible.role: Accessible.Button
    implicitWidth: labelText.implicitWidth + 32 + (icon ? 28 : 0)
    implicitHeight: 48
    radius: checked ? Design.tokens.shape.medium : height/2
    color: checked ? theme.colors.primary_container
          : pointer.containsMouse ? theme.colors.surface_container_high : theme.colors.surface_container
    border.width: activeFocus ? 2 : 0
    border.color: theme.colors.primary
    scale: pointer.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: Design.tokens.motion.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Design.tokens.motion.spatial } }
    Behavior on color { ColorAnimation { duration: Design.tokens.motion.fast } }
    Row {
        anchors.centerIn: parent
        spacing: Design.tokens.space.sm
        Glyph {
            visible: chip.icon !== ""
            width: 20; height: 20
            name: chip.icon
            tint: chip.checked ? chip.theme.colors.on_primary_container : chip.theme.colors.on_surface
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            id: labelText
            text: chip.label
            color: chip.checked ? chip.theme.colors.on_primary_container : chip.theme.colors.on_surface
            font.pixelSize: Design.tokens.type.body
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { chip.forceActiveFocus(); chip.triggered() }
    }
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            chip.triggered()
            event.accepted = true
        }
    }
}

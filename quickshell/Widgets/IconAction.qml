pragma ComponentBehavior: Bound
import QtQuick
import "../Services/DesignTokens.js" as Design

Item {
    id: action
    required property var theme
    required property string icon
    required property string label
    property bool checked: false
    property bool available: true
    signal triggered()
    readonly property bool gamepadFocusable: available
    function gamepadActivate() { if (available && enabled) triggered() }
    implicitWidth: 48; implicitHeight: 48
    activeFocusOnTab: available
    Accessible.name: label
    Accessible.role: Accessible.Button
    Accessible.checkable: true
    Accessible.checked: checked
    opacity: available ? 1 : 0.45
    Rectangle {
        id: visual
        anchors.fill: parent
        radius: action.checked ? Design.tokens.shape.medium : height/2
        color: action.checked ? action.theme.colors.primary
              : pointer.containsMouse || pointer.pressed ? action.theme.colors.surface_container_high
              : "transparent"
        border.width: action.activeFocus ? 2 : 0
        border.color: action.theme.colors.primary
        scale: pointer.pressed ? 0.94 : 1
        Behavior on scale {
            NumberAnimation {
                duration: Design.tokens.motion.fast
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Design.tokens.motion.spatial
            }
        }
        Behavior on color { ColorAnimation { duration: Design.tokens.motion.normal } }
        Glyph {
            anchors.centerIn: parent
            width: 24; height: 24
            name: action.icon
            tint: action.checked ? action.theme.colors.on_primary : action.theme.colors.on_surface_variant
        }
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: action.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { action.forceActiveFocus(); action.triggered() }
    }
    Keys.onPressed: function(event) {
        if (available && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
            triggered()
            event.accepted = true
        }
    }
}

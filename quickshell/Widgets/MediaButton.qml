pragma ComponentBehavior: Bound
import QtQuick
import "../Services/DesignTokens.js" as Design

Rectangle {
    id: button
    required property var ink
    required property string symbol
    required property string label
    property bool available: true
    property bool selected: false
    property bool prominent: false
    signal triggered()
    readonly property bool gamepadFocusable: available
    function gamepadActivate() { if (available) triggered() }
    readonly property color foreground: prominent || selected ? ink.onAccent : ink.text
    radius: height/2
    color: prominent || selected ? ink.accent : ink.soft
    opacity: available ? 1 : 0.38
    activeFocusOnTab: available
    Accessible.name: label; Accessible.role: Accessible.Button
    border.width: activeFocus ? 2 : 0
    border.color: foreground
    Behavior on color { ColorAnimation { duration: Design.tokens.motion.fast } }
    MediaIcon {
        anchors.fill: parent
        symbol: button.symbol
        tint: button.foreground
        iconSize: button.prominent ? 24 : 20
    }
    MouseArea {
        anchors.fill: parent; enabled: button.available; cursorShape: Qt.PointingHandCursor
        onClicked: { button.forceActiveFocus(); button.triggered() }
    }
    Keys.onPressed: function(event) {
        if (available && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
            triggered(); event.accepted=true
        }
    }
}

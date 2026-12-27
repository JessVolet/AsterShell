pragma ComponentBehavior: Bound
import QtQuick
import "../Services/DesignTokens.js" as Design

// Shared quick setting tile for the shell and lock screen.
Rectangle {
    id: tile
    required property var ink
    required property string label
    required property string detail
    required property string icon
    property bool compact: false
    property bool selected: false
    property bool available: true
    signal triggered()
    readonly property bool gamepadFocusable: available
    function gamepadActivate() { if (available && enabled) triggered() }
    radius: compact ? Design.tokens.shape.medium : Design.tokens.shape.large
    color: selected || pointer.pressed ? ink.accent : ink.soft
    activeFocusOnTab: available
    Accessible.name: label+", "+detail; Accessible.role: Accessible.Button
    border.width: activeFocus ? 2 : 0; border.color: ink.text
    scale: pointer.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: Design.tokens.motion.fast } }
    Behavior on color { ColorAnimation { duration: Design.tokens.motion.fast } }
    Rectangle {
        visible: !tile.compact
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: 48; height: 48; radius: 19; color: tile.selected || pointer.pressed ? Qt.alpha(tile.ink.onAccent,0.14) : tile.ink.raised
    }
    Glyph {
        x: tile.compact ? 12 : 23; anchors.verticalCenter: parent.verticalCenter
        width: tile.compact ? 23 : 26; height: width; name: tile.icon
        tint: !tile.available ? tile.ink.secondary : tile.selected || pointer.pressed ? tile.ink.onAccent : tile.ink.text
    }
    Text {
        x: tile.compact ? 44 : 70; y: tile.compact ? 6 : 14
        width: Math.max(0,parent.width-x-8); text: tile.label
        color: !tile.available ? tile.ink.secondary : tile.selected || pointer.pressed ? tile.ink.onAccent : tile.ink.text
        font.pixelSize: tile.compact ? 16 : 18; font.weight: Font.DemiBold; elide: Text.ElideRight
    }
    Text {
        x: tile.compact ? 44 : 70; y: tile.compact ? 27 : 40
        width: Math.max(0,parent.width-x-8); text: tile.detail
        color: tile.selected || pointer.pressed ? tile.ink.onAccent : tile.ink.secondary
        font.pixelSize: tile.compact ? 12 : 14; elide: Text.ElideRight
    }
    MouseArea {
        id: pointer
        anchors.fill: parent; enabled: tile.available; cursorShape: Qt.PointingHandCursor
        onClicked: { tile.forceActiveFocus(); tile.triggered() }
    }
    Keys.onPressed: function(event) {
        if (available && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
            triggered(); event.accepted=true
        }
    }
}

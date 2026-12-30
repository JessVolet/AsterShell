pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"

FocusScope {
    id: item
    required property var theme
    required property string label
    property string iconName: "settings"
    property bool selected: false
    property bool indented: false
    property bool animatedFocus: false
    property bool pointerFocused: false
    signal triggered()
    signal previewed()
    function focusFromPointer() {
        pointerFocused=true
        forceActiveFocus(Qt.MouseFocusReason)
    }
    onActiveFocusChanged: if (!activeFocus) pointerFocused=false
    readonly property bool gamepadFocusable: enabled
    function gamepadActivate() { if (enabled) triggered() }
    width: parent ? parent.width : 220
    implicitHeight: 48
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: gamepadActivate()

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: item.indented ? 18 : 0
        radius: 14
        color: item.selected ? item.theme.colors.primary_container :
               hover.containsMouse ? item.theme.colors.surface_container_high : "transparent"
        border.width: item.activeFocus && !item.pointerFocused && !item.animatedFocus ? 2 : 0
        border.color: item.theme.colors.primary
    }
    Glyph {
        x: item.indented ? 27 : 12
        anchors.verticalCenter: parent.verticalCenter
        width: 24; height: 24
        name: item.iconName
        tint: item.selected ? item.theme.colors.on_primary_container : item.theme.colors.on_surface_variant
    }
    Text {
        x: item.indented ? 60 : 48
        width: Math.max(1,parent.width-x-8)
        anchors.verticalCenter: parent.verticalCenter
        text: item.label
        elide: Text.ElideRight
        color: item.selected ? item.theme.colors.on_primary_container : item.theme.colors.on_surface
        font.pixelSize: 16
        font.weight: item.selected ? Font.DemiBold : Font.Medium
    }
    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: if (item.enabled) item.previewed()
        onPositionChanged: if (item.enabled) item.previewed()
        onClicked: { item.focusFromPointer(); item.gamepadActivate() }
    }
    Keys.onPressed: function(event) {
        if (event.key===Qt.Key_Return || event.key===Qt.Key_Enter || event.key===Qt.Key_Space) {
            gamepadActivate(); event.accepted=true
        }
    }
}

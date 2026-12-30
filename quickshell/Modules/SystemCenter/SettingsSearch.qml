pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"

Item {
    id: search
    required property var theme
    property string query: ""
    signal editRequested(var field, string value, bool secret)
    readonly property bool gamepadFocusable: true
    function gamepadActivate() { editRequested(search, query, false) }
    function applyVirtualText(value) { query=value }
    width: parent ? parent.width : 220
    implicitHeight: 46
    activeFocusOnTab: true
    Rectangle {
        anchors.fill: parent
        radius: 14
        color: search.theme.colors.surface_container_high
        border.width: input.activeFocus || search.activeFocus ? 2 : 0
        border.color: search.theme.colors.primary
    }
    Glyph {
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: 20; height: 20; name: "search"
        tint: search.theme.colors.on_surface_variant
    }
    TextInput {
        id: input
        x: 40; width: Math.max(1,parent.width-x-66)
        anchors.verticalCenter: parent.verticalCenter
        text: search.query
        color: search.theme.colors.on_surface
        selectionColor: search.theme.colors.primary
        font.pixelSize: 15
        clip: true
        selectByMouse: true
        onTextChanged: if (text!==search.query) search.query=text
        Text {
            visible: !input.text && !input.activeFocus
            text: "Buscar sección"
            color: search.theme.colors.on_surface_variant
            font.pixelSize: 15
        }
        Keys.onEscapePressed: function(event) {
            if (search.query) { search.query=""; event.accepted=true }
            else event.accepted=false
        }
    }
    Text {
        visible: !!search.query
        anchors.right: parent.right; anchors.rightMargin: 40
        anchors.verticalCenter: parent.verticalCenter
        text: "×"; font.pixelSize: 22; color: search.theme.colors.on_surface_variant
        MouseArea { anchors.fill: parent; onClicked: search.query="" }
    }
    Glyph {
        anchors.right: parent.right; anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 22; height: 22; name: "input.keyboard"
        tint: search.theme.colors.on_surface_variant
        MouseArea {
            anchors.fill: parent
            onClicked: search.gamepadActivate()
        }
    }
    Keys.onPressed: function(event) {
        if (event.key===Qt.Key_Return || event.key===Qt.Key_Enter || event.key===Qt.Key_Space) {
            gamepadActivate(); event.accepted=true
        }
    }
}

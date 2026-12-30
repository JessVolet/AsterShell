pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"

FocusScope {
    id: row
    required property var theme
    required property string label
    property string description: ""
    property string trailing: "›"
    property string iconName: ""
    property bool checked: false
    readonly property bool gamepadFocusable: enabled
    signal triggered()
    function gamepadActivate() { if (enabled) triggered() }
    width: parent ? parent.width : 300
    implicitHeight: Math.max(60, textColumn.implicitHeight+24)
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.55
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.description: description
    Accessible.onPressAction: gamepadActivate()

    SettingsCardSurface {
        ownerTheme: row.theme
    }
    Rectangle {
        anchors.fill: parent
        radius: 16
        color: row.checked ? row.theme.colors.primary_container :
               hover.containsMouse && row.enabled ? Qt.alpha(row.theme.colors.on_surface,0.06) : "transparent"
        border.width: row.activeFocus ? 2 : 0
        border.color: row.theme.colors.primary
    }
    Glyph {
        id: icon
        visible: row.iconName.length>0
        x: 16; anchors.verticalCenter: parent.verticalCenter
        width: 26; height: 26
        name: row.iconName
        tint: row.checked ? row.theme.colors.on_primary_container : row.theme.colors.on_surface_variant
    }
    Column {
        id: textColumn
        x: icon.visible ? 56 : 16
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(1,parent.width-x-tail.width-28)
        spacing: 3
        Text {
            width: parent.width; text: row.label
            color: row.checked ? row.theme.colors.on_primary_container : row.theme.colors.on_surface
            font.pixelSize: 18; font.weight: Font.DemiBold; elide: Text.ElideRight
        }
        Text {
            width: parent.width; text: row.description; visible: text.length>0
            color: row.checked ? row.theme.colors.on_primary_container : row.theme.colors.on_surface_variant
            font.pixelSize: 14; wrapMode: Text.WordWrap
        }
    }
    Text {
        id: tail
        anchors.right: parent.right; anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        text: row.trailing
        color: row.checked ? row.theme.colors.on_primary_container : row.theme.colors.on_surface_variant
        font.pixelSize: 22
    }
    MouseArea {
        id: hover
        anchors.fill: parent
        enabled: row.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { row.forceActiveFocus(); row.gamepadActivate() }
    }
    Keys.onPressed: function(event) {
        if (event.key===Qt.Key_Return || event.key===Qt.Key_Enter || event.key===Qt.Key_Space) {
            gamepadActivate(); event.accepted=true
        }
    }
}

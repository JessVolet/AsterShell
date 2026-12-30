pragma ComponentBehavior: Bound
import QtQuick
import qs.DCommon.Widgets as Dux

FocusScope {
    id: chip
    required property var theme
    required property string label
    property string icon: ""
    property bool checked: false
    property bool navigationHighlighted: false
    signal triggered()
    readonly property bool gamepadFocusable: enabled
    function gamepadActivate() {
        if (enabled) triggered()
    }

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight
    Dux.DButton {
        id: button
        anchors.fill: parent
        focus: true
        enabled: chip.enabled
        text: chip.label
        iconName: chip.icon
        variant: chip.checked ? "filled" : "tonal"
        onClicked: {
            chip.forceActiveFocus()
            chip.triggered()
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        z: 2
        visible: chip.navigationHighlighted || (chip.activeFocus && !button.visualFocus)
        color: "transparent"
        radius: height / 2
        border.width: 2
        border.color: chip.theme.colors.primary
    }
    Accessible.name: label
}

pragma ComponentBehavior: Bound
import QtQuick
import qs.DCommon.Widgets as Dux

FocusScope {
    id: chip
    required property var theme
    required property string label
    property string icon: ""
    property bool checked: false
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
    Accessible.name: label
}

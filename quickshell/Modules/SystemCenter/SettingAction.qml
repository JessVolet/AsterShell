pragma ComponentBehavior: Bound
import QtQuick
import qs.DCommon.Settings as Dux

FocusScope {
    id: row
    required property var theme
    required property string label
    property string description: ""
    property string trailing: "›"
    property bool checked: false
    readonly property bool gamepadFocusable: enabled
    signal triggered()
    function gamepadActivate() {
        if (enabled) triggered()
    }
    width: parent ? parent.width : 300
    implicitHeight: setting.implicitHeight

    Dux.SettingsRow {
        id: setting
        anchors.fill: parent
        title: row.label
        subtitle: row.description
        active: row.checked
        clickable: true
        focus: true
        enabled: row.enabled
        onClicked: function(keyboard) { row.triggered() }
        Text {
            text: row.trailing
            color: setting.contentColor
            font.pixelSize: 20
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: swatch
    required property var theme
    required property color sample
    required property string label
    property bool checked: false
    signal triggered()
    readonly property bool gamepadFocusable: enabled
    function gamepadActivate() { if (enabled) triggered() }
    implicitWidth: 64; implicitHeight: 68
    activeFocusOnTab: true
    Accessible.role: Accessible.RadioButton
    Accessible.name: label
    Accessible.checked: checked
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter; y: 3
        width: 44; height: 44; radius: 22
        color: swatch.sample
        border.width: swatch.checked || swatch.activeFocus ? 3 : 1
        border.color: swatch.activeFocus ? swatch.theme.colors.primary : swatch.theme.colors.outline
        Text {
            anchors.centerIn: parent
            visible: swatch.checked; text: "✓"
            color: "white"
            style: Text.Outline; styleColor: "#252525"
            font.pixelSize: 22; font.weight: Font.Bold
        }
    }
    Text {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
        text: swatch.label; color: swatch.theme.colors.on_surface; font.pixelSize: 14
    }
    MouseArea {
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
        onClicked: { swatch.forceActiveFocus(); swatch.gamepadActivate() }
    }
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            gamepadActivate(); event.accepted=true
        }
    }
}

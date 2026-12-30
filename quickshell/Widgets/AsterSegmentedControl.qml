pragma ComponentBehavior: Bound
import QtQuick

Row {
    id: control
    required property var theme
    property var options: []
    property string value: ""
    signal selected(string value)
    spacing: 4
    Repeater {
        model: control.options
        delegate: Rectangle {
            id: segment
            required property var modelData
            readonly property bool chosen: control.value === modelData.id
            readonly property bool gamepadFocusable: enabled
            function gamepadActivate() { control.selected(modelData.id) }
            width: Math.max(72,caption.implicitWidth+28); height: 48
            radius: chosen ? height/2 : 14
            color: chosen ? control.theme.colors.primary_container : control.theme.colors.surface_container_high
            border.width: activeFocus ? 2 : 0
            border.color: control.theme.colors.primary
            activeFocusOnTab: true
            Accessible.role: Accessible.RadioButton
            Accessible.name: modelData.label
            Accessible.checked: chosen
            Text {
                id: caption
                anchors.centerIn: parent
                text: (segment.chosen ? "✓  " : "") + segment.modelData.label
                color: segment.chosen ? control.theme.colors.on_primary_container : control.theme.colors.on_surface
                font.pixelSize: 16
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: { segment.forceActiveFocus(); segment.gamepadActivate() }
            }
            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    gamepadActivate(); event.accepted=true
                }
            }
        }
    }
}

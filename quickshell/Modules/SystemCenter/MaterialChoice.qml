pragma ComponentBehavior: Bound
import QtQuick

FocusScope {
    id: choice
    required property var theme
    required property string label
    required property bool glass
    property bool selected: false
    signal chosen()
    readonly property bool gamepadFocusable: enabled
    function gamepadActivate() { if (enabled) chosen() }
    implicitHeight: 94
    activeFocusOnTab: true
    Accessible.role: Accessible.RadioButton
    Accessible.name: label
    Accessible.checked: selected
    Accessible.onPressAction: gamepadActivate()
    Rectangle {
        anchors.fill: parent
        radius: 16
        color: choice.theme.colors.surface_container
        border.width: choice.selected || choice.activeFocus ? 2 : 1
        border.color: choice.selected || choice.activeFocus ? choice.theme.colors.primary : choice.theme.colors.outline_variant
    }
    Item {
        x: 10; y: 10; width: parent.width-20; height: 40
        Repeater {
            model: 4
            delegate: Rectangle {
                required property int index
                x: index * parent.width/4; width: parent.width/4; height: parent.height
                color: index % 2 ? choice.theme.colors.primary_container : choice.theme.colors.secondary_container
            }
        }
        Rectangle {
            anchors.centerIn: parent
            width: parent.width*0.78; height: 28; radius: 8
            color: Qt.alpha(choice.theme.colors.surface_container_high,choice.glass ? 0.72 : 1)
            border.color: choice.theme.colors.outline_variant
        }
    }
    Text {
        x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 10
        text: (choice.selected ? "✓  " : "") + choice.label
        color: choice.selected ? choice.theme.colors.primary : choice.theme.colors.on_surface
        font.pixelSize: 16; font.weight: Font.DemiBold
    }
    MouseArea {
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
        onClicked: { choice.forceActiveFocus(); choice.gamepadActivate() }
    }
    Keys.onPressed: function(event) {
        if (event.key===Qt.Key_Return || event.key===Qt.Key_Enter || event.key===Qt.Key_Space) {
            gamepadActivate(); event.accepted=true
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import "../Services/DesignTokens.js" as Design
import "../DCommon/Common" as Physics

Item {
    id: control
    required property var theme
    property bool checked: false
    property bool reduceMotion: theme.reduceMotion
    property string label: "Interruptor"
    signal toggled(bool checked)
    readonly property bool gamepadFocusable: enabled
    function gamepadActivate() { if (enabled) toggled(!checked) }
    implicitWidth: 72; implicitHeight: 48
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checked: checked
    Physics.SpringMotion {
        id: motion
        reducedMotion: control.reduceMotion
        stiffness: Design.tokens.motion.springs.spatial.stiffness
        damping: Design.tokens.motion.springs.spatial.damping
        mass: Design.tokens.motion.springs.spatial.mass
        Component.onCompleted: snapTo(control.checked ? 1 : 0)
    }
    onCheckedChanged: motion.retarget(checked ? 1 : 0)
    Rectangle {
        anchors.centerIn: parent
        width: 64; height: 32; radius: 16
        color: control.checked ? control.theme.colors.primary : control.theme.colors.surface_container_high
        border.width: control.activeFocus ? 2 : 1
        border.color: control.activeFocus ? control.theme.colors.primary : control.theme.colors.outline
        Behavior on color { ColorAnimation { duration: control.reduceMotion ? 0 : Design.tokens.motion.fast } }
        Rectangle {
            x: 4+32*Math.max(0,Math.min(1,motion.value)); anchors.verticalCenter: parent.verticalCenter
            width: pointer.pressed ? 22 : 24; height: width; radius: width/2
            color: control.checked ? control.theme.colors.on_primary : control.theme.colors.on_surface_variant
            Text {
                anchors.centerIn: parent
                text: control.checked ? "✓" : "×"
                color: control.checked ? control.theme.colors.primary : control.theme.colors.surface
                font.pixelSize: 16; font.weight: Font.Bold
            }
        }
    }
    MouseArea {
        id: pointer
        anchors.fill: parent; enabled: control.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: { control.forceActiveFocus(); control.gamepadActivate() }
    }
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            gamepadActivate(); event.accepted=true
        }
    }
}

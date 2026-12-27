import QtQuick

Item {
    id: slider
    required property var theme
    property var ink: null
    property real value: 0
    property bool available: true
    signal changed(real value)
    readonly property bool gamepadFocusable: available
    function gamepadAdjust(delta) { if (available) changed(Math.max(0, Math.min(1, value+delta*0.05))) }
    implicitHeight: 56
    activeFocusOnTab: available
    Accessible.role: Accessible.Slider
    Accessible.name: "Volumen"
    function setAt(x) {
        changed(Math.max(0, Math.min(1, (x-12)/(width-24))))
    }
    Rectangle {
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: parent.width-24; height: 12; radius: 6
        color: slider.ink ? slider.ink.outline : slider.theme.colors.surface_container_highest
        Rectangle {
            width: parent.width*Math.max(0,Math.min(1,slider.value))
            height: parent.height; radius: 6; color: slider.ink ? slider.ink.accent : slider.theme.colors.primary
        }
    }
    Rectangle {
        x: 12+(parent.width-24)*Math.max(0,Math.min(1,slider.value))-9
        anchors.verticalCenter: parent.verticalCenter
        width: 18; height: 34; radius: 9; color: slider.ink ? slider.ink.accent : slider.theme.colors.primary
        border.width: slider.activeFocus ? 3 : 0
        border.color: slider.ink ? slider.ink.onAccent : slider.theme.colors.on_primary
    }
    MouseArea {
        anchors.fill: parent
        enabled: slider.available
        onPressed: function(mouse) { slider.forceActiveFocus(); slider.setAt(mouse.x) }
        onPositionChanged: function(mouse) { if (pressed) slider.setAt(mouse.x) }
    }
    Keys.onPressed: function(event) {
        if (!available) return
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
            changed(Math.max(0,Math.min(1,value+(event.key === Qt.Key_Right ? 0.05 : -0.05))))
            event.accepted = true
        }
    }
}

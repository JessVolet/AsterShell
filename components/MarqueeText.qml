import QtQuick

Item {
    id: marquee
    property string text: ""
    property color ink
    property int fontSize: 20
    property bool animate: true
    readonly property bool overflow: label.implicitWidth > width
    property real offset: 0
    implicitHeight: label.implicitHeight
    clip: true
    onTextChanged: { offset=0; motion.restart() }
    onWidthChanged: { offset=0; motion.restart() }
    Text {
        id: label
        x: marquee.offset; text: marquee.text; color: marquee.ink
        font.pixelSize: marquee.fontSize; font.weight: Font.DemiBold; textFormat: Text.PlainText
    }
    Text {
        visible: marquee.overflow && marquee.animate
        x: label.implicitWidth+36+marquee.offset
        text: marquee.text; color: marquee.ink
        font.pixelSize: marquee.fontSize; font.weight: Font.DemiBold; textFormat: Text.PlainText
    }
    SequentialAnimation {
        id: motion
        running: marquee.visible && marquee.animate && marquee.overflow
        loops: Animation.Infinite
        PauseAnimation { duration: 1800 }
        NumberAnimation {
            target: marquee; property: "offset"; from: 0; to: -(label.implicitWidth+36)
            duration: Math.max(2500,(label.implicitWidth+36)*35); easing.type: Easing.Linear
        }
        ScriptAction { script: marquee.offset=0 }
    }
    onOverflowChanged: if (!overflow) offset=0
}

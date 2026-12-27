pragma ComponentBehavior: Bound
import QtQuick

// Clip an antialiased rounded border into four independent corner brackets.
Item {
    id: corners
    property color color: "white"
    property bool active: true
    property bool reduceMotion: false
    property int motionMs: 180
    property real inset: 3
    property real armLength: 22
    property real cornerRadius: 8
    property real strokeWidth: 2
    property real glowStrength: 0.65
    property real reveal: active ? 1 : 0
    Behavior on reveal {
        enabled: !corners.reduceMotion
        NumberAnimation { duration: Math.max(1, corners.motionMs); easing.type: Easing.OutCubic }
    }
    readonly property real pad: Math.max(strokeWidth/2+4, inset)
    readonly property real arm: Math.min(Math.max(0, armLength), Math.max(0,(width-2*pad)/2), Math.max(0,(height-2*pad)/2))
    opacity: reveal
    visible: reveal > 0 && arm > 0
    Repeater {
        model: 4
        delegate: Item {
            id: corner
            required property int index
            readonly property bool isRight: index % 2 === 1
            readonly property bool isBottom: index >= 2
            readonly property real reach: corners.arm + corners.pad
            x: isRight ? corners.width-reach : 0
            y: isBottom ? corners.height-reach : 0
            width: reach; height: reach
            clip: true
            Repeater {
                model: 2
                delegate: Rectangle {
                    required property int index
                    x: (corner.isRight ? -corner.x : 0) + corners.pad
                    y: (corner.isBottom ? -corner.y : 0) + corners.pad
                    width: Math.max(0,corners.width-2*corners.pad)
                    height: Math.max(0,corners.height-2*corners.pad)
                    radius: corners.cornerRadius
                    antialiasing: true
                    color: "transparent"
                    border.width: corners.strokeWidth + (index === 0 ? 4 : 0)
                    border.color: index === 0 ? Qt.alpha(corners.color,corners.glowStrength*0.22) : corners.color
                }
            }
        }
    }
}

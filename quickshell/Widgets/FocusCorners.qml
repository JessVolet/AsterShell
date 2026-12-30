pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes

// Draw the corner strokes directly at scene resolution.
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
    readonly property real pad: Math.max(strokeWidth / 2 + 4, inset)
    readonly property real arm: Math.min(Math.max(0, armLength),
        Math.max(0, (width - 2 * pad) / 2), Math.max(0, (height - 2 * pad) / 2))
    opacity: reveal
    visible: reveal > 0 && arm > 0

    Repeater {
        model: 4
        delegate: Item {
            id: corner
            required property int index
            readonly property bool rightSide: index % 2 === 1
            readonly property bool bottomSide: index >= 2
            readonly property real reach: corners.arm + corners.pad
            readonly property real r: Math.min(corners.cornerRadius, corners.arm)
            x: rightSide ? corners.width - reach : 0
            y: bottomSide ? corners.height - reach : 0
            width: reach; height: reach

            component Stroke: Shape {
                id: stroke
                required property color ink
                required property real lineWidth
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                readonly property real p: corners.pad
                readonly property real r: corner.r
                readonly property real k: 0.55228475
                function sx(v) { return corner.rightSide ? corner.reach - v : v }
                function sy(v) { return corner.bottomSide ? corner.reach - v : v }
                ShapePath {
                    strokeColor: stroke.ink
                    strokeWidth: stroke.lineWidth
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    startX: stroke.sx(corners.pad + corners.arm)
                    startY: stroke.sy(stroke.p)
                    PathLine { x: stroke.sx(stroke.p + stroke.r); y: stroke.sy(stroke.p) }
                    PathCubic {
                        x: stroke.sx(stroke.p); y: stroke.sy(stroke.p + stroke.r)
                        control1X: stroke.sx(stroke.p + stroke.r * (1 - stroke.k))
                        control1Y: stroke.sy(stroke.p)
                        control2X: stroke.sx(stroke.p)
                        control2Y: stroke.sy(stroke.p + stroke.r * (1 - stroke.k))
                    }
                    PathLine { x: stroke.sx(stroke.p); y: stroke.sy(corners.pad + corners.arm) }
                }
            }
            Stroke {
                ink: Qt.alpha(corners.color, corners.glowStrength * 0.22)
                lineWidth: corners.strokeWidth + 4
            }
            Stroke { ink: corners.color; lineWidth: corners.strokeWidth }
        }
    }
}

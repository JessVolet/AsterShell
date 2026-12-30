pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes

// The current supervisor reports state only. This indeterminate wave never
// implies a percentage or a transfer rate.
Item {
    id: wave
    required property color ink
    required property color track
    property bool running: false
    property bool reduceMotion: false
    property real phase: 0
    property real amplitude: running ? 3.0 : 0.0
    implicitHeight: 16

    Behavior on amplitude {
        enabled: !wave.reduceMotion
        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
    }

    function path() {
        const length = Math.max(0, Math.min(width, width * 0.34))
        const travel = Math.max(0, width - length)
        const start = travel * (0.5 - 0.5 * Math.cos(phase))
        const mid = height * 0.5
        let s = "M " + start.toFixed(1) + " " + mid.toFixed(1)
        const step = 3
        for (let x = step; x <= length; x += step) {
            const edge = Math.min(1, x / 10, (length - x) / 10)
            const y = mid + wave.amplitude * edge * Math.sin(x * Math.PI / 13 - phase * 2)
            s += " L " + (start + x).toFixed(1) + " " + y.toFixed(1)
        }
        return s + " L " + (start + length).toFixed(1) + " " + mid.toFixed(1)
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        radius: 2
        color: wave.track
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        visible: wave.running || wave.amplitude > 0.05
        ShapePath {
            strokeColor: wave.ink
            strokeWidth: 4.5
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: wave.path() }
        }
    }
    NumberAnimation on phase {
        from: 0
        to: 2 * Math.PI
        duration: 1800
        loops: Animation.Infinite
        running: wave.visible && wave.running && !wave.reduceMotion
    }
}

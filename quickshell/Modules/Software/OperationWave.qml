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
    property real amplitude: running ? 3.2 : 0.0
    readonly property real segmentLength: Math.max(0, Math.min(width, width * 0.34))
    readonly property real segmentStart: Math.max(0, (width - segmentLength) * (0.5 - 0.5 * Math.cos(phase)))
    readonly property real segmentEnd: segmentStart + segmentLength
    readonly property real gap: 8
    readonly property real trackHeight: 4
    implicitHeight: 16

    Behavior on amplitude {
        enabled: !wave.reduceMotion
        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
    }

    function path() {
        const length = wave.segmentLength
        const start = wave.segmentStart
        const mid = height * 0.5
        if (length <= 0) return ""
        let s = "M " + start.toFixed(1) + " " + mid.toFixed(1)
        const step = 3
        for (let x = step; x <= length; x += step) {
            const edge = Math.min(1, x / 10, (length - x) / 10)
            const y = mid + wave.amplitude * edge * Math.sin(x * Math.PI / 14 - phase * 2.2)
            s += " L " + (start + x).toFixed(1) + " " + y.toFixed(1)
        }
        return s + " L " + (start + length).toFixed(1) + " " + mid.toFixed(1)
    }

    // Split track around the active wave segment (M3 Expressive gap).
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: 0
        width: Math.max(0, wave.segmentStart - wave.gap)
        height: wave.trackHeight
        radius: wave.trackHeight * 0.5
        color: wave.track
        visible: wave.running && width > 2
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: wave.segmentEnd + wave.gap
        width: Math.max(0, wave.width - x)
        height: wave.trackHeight
        radius: wave.trackHeight * 0.5
        color: wave.track
        visible: wave.running && width > 2
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: wave.width
        height: wave.trackHeight
        radius: wave.trackHeight * 0.5
        color: wave.track
        visible: !wave.running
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
        duration: 2100
        loops: Animation.Infinite
        running: wave.visible && wave.running && !wave.reduceMotion
    }
}

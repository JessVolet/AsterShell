pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import "../Services/DesignTokens.js" as Design
import "../DCommon/Common" as Physics

Item {
    id: bar
    required property var ink
    property real position: 0
    property real duration: 0
    property bool available: false
    property bool playing: false
    property bool reduceMotion: false
    property real phase: 0
    readonly property real amplitude: waveMotion.value * Design.tokens.wave.amplitude
    property bool dragging: false
    property real dragValue: 0
    readonly property real fraction: Math.max(0,Math.min(1,dragging ? dragValue : duration > 0 ? position/duration : 0))
    signal seekRequested(real seconds)
    implicitHeight: 42
    activeFocusOnTab: available
    Accessible.name: "Posición de reproducción"; Accessible.role: Accessible.Slider
    Physics.SpringMotion {
        id: waveMotion
        enabled: !bar.reduceMotion && bar.visible
        reducedMotion: bar.reduceMotion
        stiffness: Design.tokens.motion.springs.effects.stiffness
        damping: Design.tokens.motion.springs.effects.damping
        mass: Design.tokens.motion.springs.effects.mass
        Component.onCompleted: snapTo(bar.playing && !bar.dragging ? 1 : 0)
    }
    onPlayingChanged: waveMotion.retarget(playing && !dragging ? 1 : 0)
    onDraggingChanged: waveMotion.retarget(playing && !dragging ? 1 : 0)
    onReduceMotionChanged: {
        if (reduceMotion) waveMotion.snapTo(0)
        else waveMotion.retarget(playing && !dragging ? 1 : 0)
    }
    NumberAnimation on phase {
        from: 0; to: 2*Math.PI
        duration: Design.tokens.wave.periodMs
        loops: Animation.Infinite
        running: bar.visible && bar.playing && bar.available && !bar.dragging && !bar.reduceMotion
    }
    function wave() {
        const end=Math.max(0,(width-16)*fraction), y=10
        let path="M 0 "+y
        const stop=Math.max(0,end-Design.tokens.wave.thumbGap-7)
        for (let x=2;x<stop;x+=2) {
            const envelope=Math.min(1,x/5,Math.max(0,(stop-x)/5))
            path+=" L "+x+" "+(y+amplitude*envelope*Math.sin(2*Math.PI*x/Design.tokens.wave.wavelength-phase))
        }
        return path+" L "+stop+" "+y
    }
    function at(x) { return Math.max(0,Math.min(1,(x-8)/Math.max(1,width-16))) }
    function stamp(seconds) {
        const n=Math.max(0,Math.floor(seconds || 0))
        return Math.floor(n/60)+":"+("0"+n%60).slice(-2)
    }
    Item {
        x: 8; y: 0; width: parent.width-16; height: 20
        Rectangle {
            x: Math.min(parent.width, Math.max(0,parent.width*bar.fraction+7+Design.tokens.wave.thumbGap))
            width: Math.max(0,parent.width-x); height: 4; radius: 2
            anchors.verticalCenter: parent.verticalCenter
            color: bar.ink.outline
        }
        Shape {
            anchors.fill: parent
            ShapePath {
                strokeColor: bar.ink.accent; strokeWidth: 3
                fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathSvg { path: bar.wave() }
            }
        }
        Rectangle {
            x: parent.width*bar.fraction-7; y: 3
            width: 14; height: 14; radius: 7; color: bar.ink.accent
            border.width: bar.activeFocus ? 2 : 0; border.color: bar.ink.onAccent
        }
    }
    Text {
        x: 4; y: 23; text: bar.stamp(bar.dragging ? bar.dragValue*bar.duration : bar.position)
        color: bar.ink.secondary; font.pixelSize: 12
    }
    Text {
        anchors.right: parent.right; anchors.rightMargin: 4; y: 23
        text: bar.duration > 0 ? bar.stamp(bar.duration) : "—"
        color: bar.ink.secondary; font.pixelSize: 12
    }
    MouseArea {
        anchors.fill: parent; enabled: bar.available
        onPressed: function(mouse) { bar.forceActiveFocus(); bar.dragValue=bar.at(mouse.x); bar.dragging=true }
        onPositionChanged: function(mouse) { if (pressed) bar.dragValue=bar.at(mouse.x) }
        onReleased: { bar.seekRequested(bar.dragValue*bar.duration); bar.dragging=false }
        onCanceled: bar.dragging=false
    }
    Keys.onPressed: function(event) {
        if (!available || (event.key !== Qt.Key_Left && event.key !== Qt.Key_Right)) return
        seekRequested(Math.max(0,Math.min(duration,position+(event.key === Qt.Key_Left ? -5 : 5))))
        event.accepted=true
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import "../Services/DesignTokens.js" as Design

// A bounded, event-driven wave on the wallpaper layer. No idle render loop.
Item {
    id: aqua
    required property color tint
    property bool enabledByUser: false
    property bool foreground: false
    property bool reduceMotion: false
    property vector2d origin: Qt.vector2d(0.5,0.5)
    property real strength: 0
    property real progress: 1
    property double lastEvent: 0
    readonly property bool supported: GraphicsInfo.api !== GraphicsInfo.Software
    readonly property bool allowed: enabledByUser && foreground && !reduceMotion && supported
    function ripple(x,y,power) {
        const now=Date.now()
        if (!allowed || now-lastEvent<100) return
        lastEvent=now
        origin=Qt.vector2d(Math.max(0,Math.min(1,x)),Math.max(0,Math.min(1,y)))
        strength=Math.max(0,Math.min(1,power))
        wave.restart()
    }
    onAllowedChanged: if (!allowed && wave) { wave.stop(); progress=1 }
    NumberAnimation {
        id: wave
        target: aqua; property: "progress"; from: 0; to: 1
        duration: Design.tokens.motion.slow*2
        easing.type: Easing.OutCubic
    }
    Loader {
        anchors.fill: parent
        active: aqua.allowed && wave.running
        sourceComponent: ShaderEffect {
            property vector2d origin: aqua.origin
            property vector2d resolution: Qt.vector2d(Math.max(1,width),Math.max(1,height))
            property real progress: aqua.progress
            property real strength: aqua.strength
            property color tint: aqua.tint
            fragmentShader: Qt.resolvedUrl("../Shaders/qsb/aqua.frag.qsb")
        }
    }
}

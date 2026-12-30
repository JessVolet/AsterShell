import QtQuick
import "../../DCommon/Common/SpringMath.js" as Spring
import "../../Services/DesignTokens.js" as Design
import "../../Services/NavigationMotion.js" as Motion

Rectangle {
    id: focus
    required property rect targetRect
    required property color tint
    property bool active: false
    property bool reduceMotion: false
    property bool initialized: false
    property bool moving: false
    property var positions: [0,0,0,0]
    property var velocities: [0,0,0,0]
    x: positions[0]; y: positions[1]
    width: Math.max(0,positions[2]); height: Math.max(0,positions[3])
    radius: Math.min(24,height/2)
    color: "transparent"
    border.width: 3
    border.color: tint
    opacity: active && initialized ? 1 : 0
    visible: opacity > 0
    function retarget() {
        if (!active || targetRect.width <= 0) return
        if (!initialized || reduceMotion) {
            positions=[targetRect.x,targetRect.y,targetRect.width,targetRect.height]
            velocities=[0,0,0,0]
            initialized=true; moving=false
        } else moving=true
    }
    function advance(seconds) {
        if (seconds <= 0) return
        const s=Design.tokens.motion.springs.spatial
        const m=Spring.coefficients(s.stiffness,s.damping,s.mass,Math.min(seconds,0.05))
        const targets=[targetRect.x,targetRect.y,targetRect.width,targetRect.height]
        const p=positions.slice(), v=velocities.slice()
        let unsettled=false
        for (let i=0;i<4;++i) {
            const d=p[i]-targets[i]
            const np=targets[i]+m[0]*d+m[1]*v[i]
            const nv=m[2]*d+m[3]*v[i]
            if (Math.abs(np-targets[i])<0.25 && Math.abs(nv)<0.25) { p[i]=targets[i]; v[i]=0 }
            else { p[i]=np; v[i]=nv; unsettled=true }
        }
        positions=p; velocities=v; moving=unsettled
    }
    onTargetRectChanged: retarget()
    onActiveChanged: {
        if (active) retarget()
        else { initialized=false; moving=false }
    }
    onReduceMotionChanged: if (reduceMotion) retarget()
    FrameAnimation {
        running: focus.active && focus.moving && !focus.reduceMotion
        onTriggered: focus.advance(frameTime)
    }
    Behavior on opacity {
        NumberAnimation { duration: Motion.effectDuration(150,focus.reduceMotion); easing.type: Easing.OutCubic }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import "../DCommon/Common" as Physics
import "../Services/DesignTokens.js" as Design

Item {
    id: focus
    required property rect targetRect
    required property color tint
    property bool active: false
    property bool reduceMotion: false
    property real rx: 0
    property real ry: 0
    property real rw: 0
    property real rh: 0
    property bool initialized: false
    function updateTarget() {
        if (!active || targetRect.width <= 0 || targetRect.height <= 0) return
        if (!initialized) {
            mx.snapTo(targetRect.x); my.snapTo(targetRect.y)
            mw.snapTo(targetRect.width); mh.snapTo(targetRect.height)
            initialized=true
        } else {
            mx.retarget(targetRect.x); my.retarget(targetRect.y)
            mw.retarget(targetRect.width); mh.retarget(targetRect.height)
        }
    }
    onTargetRectChanged: updateTarget()
    onActiveChanged: { if (active) updateTarget(); else initialized=false }
    component Spring: Physics.SpringMotion {
        reducedMotion: focus.reduceMotion
        stiffness: Design.tokens.motion.springs.spatial.stiffness
        damping: Design.tokens.motion.springs.spatial.damping
        mass: Design.tokens.motion.springs.spatial.mass
    }
    Spring { id: mx }
    Spring { id: my }
    Spring { id: mw }
    Spring { id: mh }
    x: mx.value; y: my.value
    width: Math.max(0,mw.value); height: Math.max(0,mh.value)
    opacity: active && initialized ? 1 : 0
    visible: opacity > 0
    Behavior on opacity {
        enabled: !focus.reduceMotion
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }
    FocusCorners {
        anchors.fill: parent
        color: focus.tint; reduceMotion: focus.reduceMotion
        armLength: 30; cornerRadius: 26; strokeWidth: 3
    }
}

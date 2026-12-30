pragma ComponentBehavior: Bound
import QtQuick
import "ControlCenterGesture.js" as Gesture
import "../../DCommon/Common/SpringMath.js" as Spring

Item {
    id: gesture
    property bool available: true
    property bool reduceMotion: false
    property real progress: 0
    property bool dragging: false
    property point start: Qt.point(0,0)
    property double startedAt: 0
    property real settleVelocity: 0
    property bool settling: false
    signal committed(real progress)

    function begin(x,y) {
        settling=false
        settleVelocity=0
        start=Qt.point(x,y)
        startedAt=Date.now()
        dragging=true
        progress=0
    }
    function update(x,y) {
        if (!dragging) return
        progress=Gesture.progress(x-start.x,y-start.y)
    }
    function finish(x,y,canceled) {
        if (!dragging) return
        update(x,y)
        const distance=Math.hypot(x-start.x,y-start.y)
        dragging=false
        if (!canceled && Gesture.shouldOpen(progress,distance,Date.now()-startedAt)) {
            committed(progress)
            progress=0
        } else {
            if (reduceMotion) progress=0
            else { settleVelocity=0; settling=true }
        }
    }
    FrameAnimation {
        running: gesture.settling
        onTriggered: {
            const m=Spring.coefficients(240,28,1,Math.min(frameTime,0.05))
            const p=m[0]*gesture.progress+m[1]*gesture.settleVelocity
            const v=m[2]*gesture.progress+m[3]*gesture.settleVelocity
            if (p < 0.001 && Math.abs(v) < 0.02) {
                gesture.progress=0; gesture.settleVelocity=0; gesture.settling=false
            } else {
                gesture.progress=Math.max(0,p); gesture.settleVelocity=v
            }
        }
    }
    anchors.top: parent.top
    anchors.right: parent.right
    width: 28; height: 28
    MultiPointTouchArea {
        anchors.fill: parent
        enabled: gesture.available || gesture.dragging
        minimumTouchPoints: 1; maximumTouchPoints: 1
        mouseEnabled: false
        touchPoints: [ TouchPoint { id: finger } ]
        onPressed: gesture.begin(finger.x,finger.y)
        onUpdated: gesture.update(finger.x,finger.y)
        onReleased: gesture.finish(finger.x,finger.y,false)
        onCanceled: gesture.finish(finger.x,finger.y,true)
    }
}

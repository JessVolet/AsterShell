pragma ComponentBehavior: Bound
import QtQuick
import "../DCommon/Common/SpringMath.js" as Spring

QtObject {
    id: navigation
    required property int duration
    required property var curve
    property var focusWindow: null
    property var fallbackFocus: null
    property string modal: ""
    property point origin: Qt.point(640, 360)
    property var panelReturnFocus: null
    property var hostedReturns: []
    property var modalReturns: ({})
    property string previousModal: ""
    property string previousPanel: ""
    property string panel: ""
    property string displayPanel: ""
    property real progress: 0
    property real interactiveStart: -1
    property bool springActive: false
    property real springVelocity: 0
    signal opening(string destination)

    function currentFocus() {
        return focusWindow ? focusWindow.activeFocusItem : null
    }
    function openHosted(destination, underlyingPanel) {
        if (!destination || panel === destination) return
        const origin = panel === "status" ? (underlyingPanel || "") : panel
        if (origin) {
            const next = hostedReturns.slice()
            next.push({panel:origin, focus:panel === "status" ? null : currentFocus()})
            hostedReturns = next.slice(-8)
        }
        panel = destination
    }
    function backHosted() {
        const next = hostedReturns.slice()
        const target = next.length ? next.pop() : null
        hostedReturns = next
        panel = target ? target.panel : ""
        if (target && target.focus) restoreFocus(target.focus)
    }
    function restoreFocus(item) {
        const expectedPanel = panel, expectedModal = modal
        Qt.callLater(function() {
            if (panel !== expectedPanel || modal !== expectedModal) return
            try {
                const target = item && item.visible && item.enabled && item.forceActiveFocus ? item : fallbackFocus
                if (target && target.visible && target.enabled) target.forceActiveFocus()
            } catch (error) {
                if (fallbackFocus) fallbackFocus.forceActiveFocus()
            }
        })
    }
    onModalChanged: {
        const old = previousModal
        previousModal = modal
        let saved = Object.assign({}, modalReturns)
        if (modal && !Object.prototype.hasOwnProperty.call(saved, modal)) {
            saved[modal] = currentFocus()
        } else if (old) {
            const target = saved[old]
            delete saved[old]
            restoreFocus(target)
        }
        modalReturns = saved
    }

    onPanelChanged: {
        springActive=false
        animation.stop()
        const old = previousPanel
        previousPanel = panel
        if (panel !== "") {
            if (!old) panelReturnFocus = currentFocus()
            if (interactiveStart >= 0) {
                animation.stop()
                progress = Math.max(0,Math.min(1,interactiveStart))
                interactiveStart = -1
                springVelocity=0
                springActive=duration > 1
            } else if (displayPanel !== "" && displayPanel !== panel) progress = 0
            displayPanel = panel
            opening(panel)
            animation.to = 1
        } else {
            hostedReturns = []
            animation.to = 0
            if (!modal) restoreFocus(panelReturnFocus)
            panelReturnFocus = null
        }
        if (!springActive) animation.restart()
    }

    property FrameAnimation springDriver: FrameAnimation {
        running: navigation.springActive
        onTriggered: {
            const m=Spring.coefficients(240,28,1,Math.min(frameTime,0.05))
            const d=navigation.progress-1
            const p=1+m[0]*d+m[1]*navigation.springVelocity
            const v=m[2]*d+m[3]*navigation.springVelocity
            if (Math.abs(1-p)<0.001 && Math.abs(v)<0.02) {
                navigation.progress=1; navigation.springActive=false
            } else {
                navigation.progress=Math.max(0,Math.min(1,p)); navigation.springVelocity=v
            }
        }
    }
    property NumberAnimation animation: NumberAnimation {
        target: navigation
        property: "progress"
        duration: navigation.duration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: navigation.curve
        onFinished: if (navigation.panel === "") navigation.displayPanel = ""
    }
}

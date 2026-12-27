pragma ComponentBehavior: Bound
import QtQuick

QtObject {
    id: navigation
    required property int duration
    required property var curve
    property var focusWindow: null
    property var fallbackFocus: null
    property string modal: ""
    property point origin: Qt.point(640, 360)
    property var panelReturnFocus: null
    property var modalReturns: ({})
    property string previousModal: ""
    property string previousPanel: ""
    property string panel: ""
    property string displayPanel: ""
    property real progress: 0
    signal opening(string destination)

    function currentFocus() {
        return focusWindow ? focusWindow.activeFocusItem : null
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
        const old = previousPanel
        previousPanel = panel
        if (panel !== "") {
            if (!old) panelReturnFocus = currentFocus()
            if (displayPanel !== "" && displayPanel !== panel) progress = 0
            displayPanel = panel
            opening(panel)
            animation.to = 1
        } else {
            animation.to = 0
            if (!modal) restoreFocus(panelReturnFocus)
            panelReturnFocus = null
        }
        animation.restart()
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

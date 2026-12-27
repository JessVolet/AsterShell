pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../Widgets"
import "../../Services/Viewport.js" as Viewport

// Quickshell supplies the concrete PanelWindow backend on Wayland.
// qmllint disable uncreatable-type
PanelWindow {
    id: surface
    required property var theme
    required property var backend
    required property var systemData
    property bool opened: false
    property bool reduceMotion: false
    property int motionMs: 250
    property int uiScalePercent: 100
    signal closeRequested()
    signal captureRequested()
    visible: opened
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aster-game-overlay"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    Item {
        readonly property real factor: Viewport.scale(surface.width,surface.height,surface.uiScalePercent)
        width: surface.width/factor; height: surface.height/factor
        anchors.centerIn: parent
        scale: factor
        SessionOverlay {
            anchors.fill: parent
            theme: surface.theme
            backend: surface.backend
            systemData: surface.systemData
            reduceMotion: surface.reduceMotion
            motionMs: surface.motionMs
            visible: surface.opened
            onCloseRequested: surface.closeRequested()
            onCaptureRequested: surface.captureRequested()
        }
    }
}

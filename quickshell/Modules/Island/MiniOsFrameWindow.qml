pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../../Services/Viewport.js" as Viewport

// Subtle, click-through OS mini-frame shown around the screen edges while
// outside the Aster Shell launcher so users always know they are inside AsterOS.
PanelWindow {
    id: miniFrame

    required property var theme
    required property var preferences
    property bool launcherFocused: false
    property bool locked: false
    property bool userEnabled: true
    property real borderThickness: 3
    property real frameOpacity: 0.42
    property real cornerRadius: 14

    readonly property bool active: userEnabled && !locked && !launcherFocused
    readonly property real uiScale: Viewport.scale(width, height, preferences ? preferences.uiScalePercent : 100)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: active
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aster-mini-frame"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: 0
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Completely click-through: never blocks games, apps, or V-Action gestures.
    mask: Region {}

    IpcHandler {
        target: "miniFrame"
        function toggle(): void { miniFrame.userEnabled = !miniFrame.userEnabled }
        function show(): void { miniFrame.userEnabled = true }
        function hide(): void { miniFrame.userEnabled = false }
    }

    Item {
        id: stage
        x: 0; y: 0
        width: miniFrame.width / Math.max(0.1, miniFrame.uiScale)
        height: miniFrame.height / Math.max(0.1, miniFrame.uiScale)
        scale: miniFrame.uiScale
        transformOrigin: Item.TopLeft

        // Thin OS perimeter frame hugging the viewport.
        Rectangle {
            anchors.fill: parent
            color: "transparent"
            radius: miniFrame.cornerRadius
            border.width: miniFrame.borderThickness
            border.color: Qt.alpha(miniFrame.theme.colors.primary, miniFrame.frameOpacity)
        }

        // Minimal bottom-left OS corner mark.
        Rectangle {
            x: 10
            y: stage.height - height - 10
            width: 34
            height: 6
            radius: 3
            color: Qt.alpha(miniFrame.theme.colors.primary, Math.min(1, miniFrame.frameOpacity + 0.25))
        }
    }
}

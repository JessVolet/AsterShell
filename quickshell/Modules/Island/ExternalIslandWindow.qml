pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../../Services/System/IslandActivities.js" as Activities
import "../../Services/Viewport.js" as Viewport
import "../../Widgets"
import "../ControlCenter" as Control

// External Dynamic Island + Control Center overlay for apps and games.
// Hidden by default; drag inward/down from the top-right corner (or trigger
// via IPC "externalIsland") to reveal the exact same StatusHeader and
// ControlCenterPanel used inside the launcher.
PanelWindow {
    id: overlay

    required property var shellRoot
    required property var theme
    required property var services
    required property var preferences
    property var frameSettings: ({})
    property var notificationService: null
    property bool launcherFocused: false
    property bool locked: false
    property bool miniFrameDocked: false
    property real miniFrameThickness: 8
    readonly property rect islandRect: Qt.rect(islandPill.x, islandPill.y, islandPill.width, islandPill.height)

    // State: 0 = hidden (edge handle only), islandRevealed = pill visible,
    // controlOpen = full ControlCenterPanel visible.
    property bool islandRevealed: false
    property bool controlOpen: false
    property bool forcedVisible: false
    property real dragProgress: 0
    property bool dragging: false
    readonly property bool active: !locked && (!launcherFocused || forcedVisible || islandRevealed || controlOpen)
    readonly property bool reduceMotion: !!preferences && !!preferences.reduceMotion
    readonly property real uiScale: Viewport.scale(width, height, preferences ? preferences.uiScalePercent : 100)

    property real revealProgress: (islandRevealed || controlOpen) ? 1 : dragProgress
    Behavior on revealProgress {
        enabled: !overlay.dragging && !overlay.reduceMotion
        NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
    }

    property real controlProgress: controlOpen ? 1 : 0
    Behavior on controlProgress {
        enabled: !overlay.reduceMotion
        NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
    }

    function showIsland() {
        forcedVisible = true
        autoHideTimer.restart()
        // Preload the surface on the current frame before animating open.
        Qt.callLater(function() { overlay.islandRevealed = true })
    }
    function hideAll() {
        controlOpen = false
        islandRevealed = false
        forcedVisible = false
        dragProgress = 0
        autoHideTimer.stop()
    }
    function openControl(page) {
        forcedVisible = true
        islandRevealed = true
        autoHideTimer.stop()
        // Let the island dock render before expanding the Control Center animation.
        Qt.callLater(function() {
            overlay.controlOpen = true
            if (page === "battery") controlCenter.openTab("tdp")
        })
    }
    function toggle() {
        if (controlOpen || islandRevealed) hideAll()
        else showIsland()
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: active
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aster-external-island"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: controlOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // Only intercept input on the slim top-right gesture zone when hidden,
    // on the island pill when revealed, or full-screen while the Control Center is open.
    mask: Region {
        item: overlay.controlOpen ? fullMask : (overlay.islandRevealed ? islandPill : cornerHandle)
    }
    Item { id: fullMask; anchors.fill: parent }

    Timer {
        id: autoHideTimer
        interval: 6000
        onTriggered: {
            if (!overlay.controlOpen && !pillHover.hovered) {
                overlay.islandRevealed = false
                overlay.forcedVisible = false
            }
        }
    }

    IpcHandler {
        target: "externalIsland"
        function show(): void { overlay.showIsland() }
        function hide(): void { overlay.hideAll() }
        function toggle(): void { overlay.toggle() }
        function openControl(): void { overlay.openControl("overview") }
    }

    Control.ControlCenterController {
        id: controlData
        services: overlay.services
        preferences: overlay.preferences
        notificationService: overlay.notificationService
        onPowerRequested: function(action) { overlay.shellRoot.powerAction(action) }
    }

    Item {
        id: stage
        x: 0; y: 0
        width: overlay.width / Math.max(0.1, overlay.uiScale)
        height: overlay.height / Math.max(0.1, overlay.uiScale)
        scale: overlay.uiScale
        transformOrigin: Item.TopLeft

    // Top-right edge/corner drag handle (invisible while idle so games stay clean).
    Item {
        id: cornerHandle
        x: stage.width - width
        y: 0
        width: 140
        height: 28
        z: 30

        // Subtle pull indicator pill that appears while dragging from the corner.
        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 4
            width: 56 + overlay.dragProgress * 28
            height: 4
            radius: 2
            color: Qt.alpha(overlay.theme.colors.primary, 0.25 + overlay.dragProgress * 0.75)
            opacity: overlay.dragging ? 1 : 0
            Behavior on opacity {
                enabled: !overlay.reduceMotion
                NumberAnimation { duration: 120 }
            }
        }

        DragHandler {
            id: cornerDrag
            target: null
            dragThreshold: 6
            acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Mouse | PointerDevice.TouchPad
            onActiveChanged: {
                if (active) {
                    overlay.dragging = true
                } else {
                    const shouldOpen = overlay.dragProgress >= 0.35
                    overlay.dragging = false
                    overlay.dragProgress = 0
                    if (shouldOpen) overlay.showIsland()
                }
            }
            onTranslationChanged: {
                const distance = Math.max(0, translation.y * 0.9 - translation.x * 0.35)
                overlay.dragProgress = Math.max(0, Math.min(1, distance / 90))
            }
        }
        TapHandler {
            acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Mouse
            onTapped: overlay.showIsland()
        }
    }

    // Scrim behind the open Control Center (click outside closes everything).
    Rectangle {
        anchors.fill: parent
        z: 10
        visible: overlay.controlOpen || overlay.controlProgress > 0.01
        color: Qt.alpha(overlay.theme.colors.scrim, 0.32 * overlay.controlProgress)
        MouseArea {
            anchors.fill: parent
            enabled: overlay.controlOpen
            onClicked: overlay.hideAll()
        }
    }

    // Same seamless connected surface used inside the launcher.
    Control.ControlCenterDock {
        id: dock
        z: 15
        theme: overlay.theme
        headerBounds: ({
            left: islandPill.x,
            width: islandPill.width,
            right: islandPill.x + islandPill.width
        })
        progress: overlay.controlProgress
        opacity: overlay.controlProgress
        visible: overlay.controlOpen || overlay.controlProgress > 0.01
    }

    // External Dynamic Island pill (top-right corner), reusing StatusHeader.
    Item {
        id: islandPill
        x: stage.width - width - (overlay.miniFrameDocked ? overlay.miniFrameThickness + 4 : 16)
        y: (overlay.miniFrameDocked ? overlay.miniFrameThickness + 2 : 14) - (1 - overlay.revealProgress) * 76
        width: Math.min(stage.width - 32, 420)
        height: 56
        z: 20
        opacity: overlay.revealProgress
        visible: overlay.revealProgress > 0.01

        HoverHandler {
            id: pillHover
            onHoveredChanged: if (hovered) autoHideTimer.stop(); else if (overlay.islandRevealed && !overlay.controlOpen) autoHideTimer.restart()
        }

        StatusHeader {
            anchors.fill: parent
            theme: overlay.theme
            timeText: overlay.shellRoot.timeText
            dateText: overlay.shellRoot.dateText
            hasBattery: overlay.shellRoot.hasBattery
            batteryLevel: overlay.shellRoot.batteryLevel
            batteryState: overlay.services.batteryState
            activities: Activities.normalize(overlay.preferences.islandActivitiesJson)
            notificationCount: overlay.notificationService ? overlay.notificationService.entries.length : 0
            expanded: overlay.controlOpen
            standalone: !overlay.controlOpen && !overlay.miniFrameDocked
            onRequested: function(page) {
                if (overlay.controlOpen && page === "overview") overlay.hideAll()
                else overlay.openControl(page)
            }
        }
    }

    // Same ControlCenterPanel as the launcher, positioned inside dock.panelRect.
    Item {
        id: panelFrame
        x: dock.panelRect.x
        y: dock.panelRect.y
        width: dock.panelRect.width
        height: dock.panelRect.height
        z: 21
        visible: overlay.controlOpen || overlay.controlProgress > 0.01
        opacity: overlay.controlProgress

        MouseArea { anchors.fill: parent; enabled: overlay.controlOpen }

        Control.ControlCenterPanel {
            id: controlCenter
            anchors.fill: parent
            theme: overlay.theme
            controller: controlData
            open: overlay.controlOpen
            progress: overlay.controlProgress
            inputMode: overlay.shellRoot.inputMode
            originPoint: Qt.point(islandPill.x + islandPill.width - dock.panelRect.x, 0)
            onClosed: overlay.hideAll()
            onSettingsRequested: {
                overlay.hideAll()
                overlay.shellRoot.openSystem("appearance")
            }
            onCaptureRequested: {
                overlay.hideAll()
                overlay.shellRoot.captureQuick()
            }
            onNotice: function(message) { overlay.shellRoot.notify(message) }
        }
    }

    // Keyboard Escape closes the open Control Center / island.
    Item {
        anchors.fill: parent
        focus: overlay.controlOpen
        Keys.onEscapePressed: overlay.hideAll()
    }
    }
}

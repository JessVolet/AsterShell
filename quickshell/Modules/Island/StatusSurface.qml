pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/System/IslandActivities.js" as Activities
import "../../Widgets"
import "../../Motion/FrameGeometry.js" as Geometry
import "../ControlCenter" as Control

Item {
    id: surface
    required property var shellRoot
    required property var theme
    required property var frameSettings
    required property var services
    required property var backdrop
    property var frameDockRegistry
    readonly property real gestureProgress: cornerGesture.progress
    readonly property bool controlVisible: (shellRoot.displayPanel === "status" &&
        (shellRoot.statusPage === "overview" || shellRoot.statusPage === "battery")) || gestureProgress > 0
    readonly property real controlProgress: shellRoot.displayPanel === "status" ? shellRoot.panelProgress : gestureProgress
    property alias shade: controlCenter
    property alias legacyShade: quickShade
    required property var preferences
    readonly property var headerBounds: Geometry.statusHeaderBounds(width,frameSettings)
    anchors.fill: parent
    z: 12

    HomeIsland {
        anchors.fill: parent
        z: 10
        visible: surface.gestureProgress <= 0 && surface.frameSettings.islandWidget === "media" &&
            ((surface.shellRoot.displayPanel === "" && !surface.shellRoot.editing) || surface.shellRoot.displayPanel === "status" || surface.shellRoot.displayPanel === "media")
        opacity: surface.shellRoot.displayPanel === "status" ? 1-surface.shellRoot.panelProgress : 1
        theme: surface.theme
        settings: surface.frameSettings
        services: surface.services
        onPlayerRequested: { surface.shellRoot.openMedia() }
    }
    StatusIsland {
        anchors.fill: parent
        frameDockRegistry: surface.frameDockRegistry
        z: 11
        theme: surface.theme
        settings: surface.frameSettings
        progress: surface.shellRoot.displayPanel === "status" &&
            surface.shellRoot.statusPage !== "overview" && surface.shellRoot.statusPage !== "battery"
            ? surface.shellRoot.panelProgress : 0
        backdrop: surface.backdrop
    }
    Item {
        anchors.fill: parent
        z: 11
        visible: surface.shellRoot.displayPanel === "status" || surface.gestureProgress > 0
        Rectangle {
            anchors.fill: parent
            visible: surface.shellRoot.displayPanel === "status" &&
                (surface.shellRoot.statusPage === "calendar" || surface.shellRoot.statusPage === "notifications")
            color: Qt.alpha(surface.theme.colors.scrim, 0.05 * surface.shellRoot.panelProgress)
            MouseArea { anchors.fill: parent; onClicked: { surface.shellRoot.closeStatus() } }
        }
        QuickShade {
            id: quickShade
            visible: surface.shellRoot.displayPanel === "status" &&
                (surface.shellRoot.statusPage === "calendar" || surface.shellRoot.statusPage === "notifications")
            anchors.fill: parent
            theme: surface.theme
            progress: surface.shellRoot.panelProgress
            tabWidth: surface.frameSettings.tabWidth
            panelWidth: surface.frameSettings.panelWidth
            page: surface.shellRoot.statusPage
            onPageRequested: function(page) { surface.shellRoot.statusPage = page }
            timeText: surface.shellRoot.timeText
            batteryText: surface.shellRoot.batteryText
            hasBattery: surface.shellRoot.hasBattery
            batteryLevel: surface.shellRoot.batteryLevel
            volume: surface.shellRoot.volume
            muted: surface.shellRoot.muted
            audioAvailable: surface.shellRoot.audioAvailable
            notifications: surface.shellRoot.notificationService ? surface.shellRoot.notificationService.entries : []
            notificationsAvailable: !!surface.shellRoot.notificationService
            onDismissRequested: function(index) {
                if (surface.shellRoot.notificationService) surface.shellRoot.notificationService.dismiss(surface.shellRoot.notificationService.entries[index])
            }
            onCloseRequested: { surface.shellRoot.closeStatus() }
            onEditRequested: surface.shellRoot.setEditing(true)
            onNotesRequested: surface.shellRoot.panel = "notes"
            onBatteryRequested: surface.shellRoot.statusPage = "battery"
            onThemeRequested: surface.shellRoot.openSystem("appearance")
            onAudioRequested: surface.shellRoot.openSystem("audio")
            onVolumeRequested: function(value) { surface.shellRoot.setVolume(value) }
            onMuteRequested: if (surface.shellRoot.audioAvailable) surface.shellRoot.setMuted(!surface.shellRoot.muted)
        }
        Control.ControlCenterController {
            id: controlData
            services: surface.services
            preferences: surface.preferences
            notificationService: surface.shellRoot.notificationService
            onPowerRequested: function(action) { surface.shellRoot.powerAction(action) }
        }
        MouseArea {
            anchors.fill: parent
            enabled: surface.controlVisible && surface.shellRoot.panel === "status"
            onClicked: surface.shellRoot.closeStatus()
        }
        Control.ControlCenterDock {
            id: dock
            theme: surface.theme
            headerBounds: surface.headerBounds
            backdrop: surface.backdrop
            progress: surface.controlVisible ? surface.controlProgress : 0
        }
        Item {
            x: dock.panelRect.x; y: dock.panelRect.y
            width: dock.panelRect.width; height: dock.panelRect.height
            visible: surface.controlVisible
            MouseArea { anchors.fill: parent; enabled: surface.shellRoot.panel === "status" }
            Control.ControlCenterPanel {
                id: controlCenter
                theme: surface.theme
                controller: controlData
                open: surface.shellRoot.panel === "status" &&
                    (surface.shellRoot.statusPage === "overview" || surface.shellRoot.statusPage === "battery")
                progress: surface.controlProgress
                inputMode: surface.shellRoot.inputMode
                originPoint: Qt.point(surface.headerBounds.right-dock.panelRect.x,0)
                onClosed: surface.shellRoot.closeStatus()
                onSettingsRequested: surface.shellRoot.openSystem("appearance")
                onCaptureRequested: surface.shellRoot.captureQuick()
                onNotice: function(message) { surface.shellRoot.notify(message) }
                onOpenChanged: if (open && surface.shellRoot.statusPage === "battery") openTab("tdp")
            }
        }
    }
    StatusHeader {
        z: 12
        x: surface.headerBounds.left
        y: 14; width: surface.headerBounds.width; height: 56
        theme: surface.theme
        timeText: surface.shellRoot.timeText
        dateText: surface.shellRoot.dateText
        hasBattery: surface.shellRoot.hasBattery
        batteryLevel: surface.shellRoot.batteryLevel
        batteryState: surface.services.batteryState
        activities: Activities.normalize(surface.preferences.islandActivitiesJson)
        notificationCount: surface.shellRoot.notificationService ? surface.shellRoot.notificationService.entries.length : 0
        expanded: surface.shellRoot.displayPanel === "status"
        standalone: false
        onRequested: function(page) {
            if (surface.shellRoot.panel === "status" && page === "overview" &&
                    (surface.shellRoot.statusPage === "overview" || surface.shellRoot.statusPage === "battery")) {
                surface.shellRoot.closeStatus()
            } else if (surface.shellRoot.panel === "status") {
                surface.shellRoot.statusPage = page
                if (page === "battery") controlCenter.openTab("tdp")
            } else surface.shellRoot.openStatus(page)
        }
    }
    SoftwareActivityPill {
        z: 15
        x: surface.headerBounds.right-width
        y: 78
        theme: surface.theme
        software: surface.services.software
        reduceMotion: surface.preferences.reduceMotion
        allowed: !surface.controlVisible && surface.shellRoot.displayPanel !== "status" &&
            !surface.shellRoot.lockPreviewOpen &&
            surface.shellRoot.contentPanel !== "software" && surface.shellRoot.contentPanel !== "clock"
        onOpenRequested: {
            surface.services.software.requestActivity()
            surface.shellRoot.openHosted("software")
        }
    }
    Control.ControlCenterGesture {
        id: cornerGesture
        z: 20
        available: surface.shellRoot.panel === "" && !surface.shellRoot.editing &&
            !surface.shellRoot.lockPreviewOpen && !surface.shellRoot.editorOpen &&
            !surface.shellRoot.frameEditorOpen
        reduceMotion: surface.theme.reduceMotion
        onCommitted: function(progress) { surface.shellRoot.openStatusInteractive(progress) }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../../Motion/FrameGeometry.js" as Geometry

Item {
    id: surface
    required property var shellRoot
    required property var theme
    required property var frameSettings
    required property var services
    required property var backdrop
    property alias shade: quickShade
    readonly property var headerBounds: Geometry.statusHeaderBounds(width,frameSettings)
    anchors.fill: parent
    z: 12

    HomeIsland {
        anchors.fill: parent
        z: 10
        visible: surface.frameSettings.islandWidget === "media" &&
            ((surface.shellRoot.displayPanel === "" && !surface.shellRoot.editing) || surface.shellRoot.displayPanel === "status" || surface.shellRoot.displayPanel === "media")
        opacity: surface.shellRoot.displayPanel === "status" ? 1-surface.shellRoot.panelProgress : 1
        theme: surface.theme
        settings: surface.frameSettings
        services: surface.services
        onPlayerRequested: { surface.shellRoot.openMedia() }
    }
    StatusIsland {
        anchors.fill: parent
        z: 11
        theme: surface.theme
        settings: surface.frameSettings
        progress: surface.shellRoot.displayPanel === "status" ? surface.shellRoot.panelProgress : 0
        backdrop: surface.backdrop
    }
    Item {
        anchors.fill: parent
        z: 11
        visible: surface.shellRoot.displayPanel === "status"
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(surface.theme.colors.scrim, 0.05 * surface.shellRoot.panelProgress)
            MouseArea { anchors.fill: parent; onClicked: { surface.shellRoot.panel = ""; surface.shellRoot.forceActiveFocus() } }
        }
        QuickShade {
            id: quickShade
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
            onCloseRequested: { surface.shellRoot.panel = ""; surface.shellRoot.forceActiveFocus() }
            onEditRequested: surface.shellRoot.setEditing(true)
            onNotesRequested: surface.shellRoot.panel = "notes"
            onBatteryRequested: surface.shellRoot.statusPage = "battery"
            onThemeRequested: surface.shellRoot.openSystem("appearance")
            onAudioRequested: surface.shellRoot.openSystem("audio")
            onVolumeRequested: function(value) { surface.shellRoot.setVolume(value) }
            onMuteRequested: if (surface.shellRoot.audioAvailable) surface.shellRoot.setMuted(!surface.shellRoot.muted)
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
        notificationCount: surface.shellRoot.notificationService ? surface.shellRoot.notificationService.entries.length : 0
        expanded: surface.shellRoot.displayPanel === "status"
        standalone: false
        onRequested: function(page) {
            if (surface.shellRoot.displayPanel === "status") surface.shellRoot.statusPage = page
            else surface.shellRoot.openStatus(page)
        }
    }
}

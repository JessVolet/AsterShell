pragma ComponentBehavior: Bound
import QtQuick
import "../Widgets"
import "./Home"
import "./Library"
import "./SystemCenter"
import "./Media"
import "./Lock"
import "../Services/GridLayout.js" as Grid
import "./Library/LibraryModel.js" as LibraryModel
import "../Services/NavigationMotion.js" as Motion
import "../Services/Viewport.js" as Viewport

Item {
    id: surface
    required property var shellRoot
    required property var theme
    required property var preferences
    required property var services
    required property var backend
    required property var frameSettings
    required property var framePreferences
    property Item wallpaperSource
    property Item surfaceBackdrop
    property var frameDockRegistry
    property bool wallpaperAvailable: false
    property url previewWallpaperUrl
    required property var lockService
    property var hapticService: null
    required property var updates
    required property var shellBackend
    required property bool fullscreen
    required property bool hasGameLayer
    anchors.fill: parent
    z: 12
    property alias library: libraryView
    property alias system: systemCenter
    property alias manager: libraryManager
    property alias assets: librarySettings
    property alias media: mediaPopup
    readonly property var history: appHost.app
    readonly property var internalApp: appHost.descriptor && shellRoot.panel === appHost.descriptor.id ? appHost.app : null
    readonly property bool connectedAppHeader: appHost.connectedHeader
    readonly property real appHeadingRight: appHost.frameHeadingRight
    readonly property real appActionsLeft: appHost.frameActionsLeft
    readonly property bool systemFrameActive: shellRoot.contentPanel === "system"
    property alias notes: notesPanel
    property alias overlay: overlayPreview
    property alias lockPreview: lockPreview
    property alias frame: frameEditor
    property alias grid: gridEditor

    LockPreview {
        anchors.fill: parent
        z: 40
        visible: surface.shellRoot.lockPreviewOpen
        enabled: visible
        theme: surface.theme
        reduceMotion: surface.preferences.reduceMotion
        motionMs: surface.frameSettings.motionMs
        services: surface.services
        wallpaper: surface.preferences.backgroundUrl
        liveNotifications: !!surface.shellRoot.notificationService
        notifications: surface.shellRoot.notificationService ? surface.shellRoot.notificationService.entries : []
        unlockMode: surface.preferences.unlockMode
        onDismissRequested: function(index) {
            if (surface.shellRoot.notificationService) surface.shellRoot.notificationService.dismiss(surface.shellRoot.notificationService.entries[index])
            else {
                const next = lockPreview.demoEntries.slice()
                next.splice(index,1)
                lockPreview.demoEntries = next
            }
        }
        id: lockPreview
        onCloseRequested: { surface.shellRoot.lockPreviewOpen = false; surface.shellRoot.forceActiveFocus() }
    }
    FrameEditor {
        id: frameEditor
        anchors.fill: parent
        z: 21
        visible: surface.shellRoot.frameEditorOpen
        theme: surface.theme
        preferences: surface.framePreferences
        onCloseRequested: { surface.shellRoot.frameEditorOpen = false; surface.shellRoot.forceActiveFocus() }
    }
    GridEditor {
        id: gridEditor
        anchors.fill: parent
        z: 20
        visible: surface.shellRoot.editorOpen
        theme: surface.theme
        layout: surface.shellRoot.layoutState
        catalog: surface.services.catalog
        selectedId: surface.shellRoot.selectedId
        onCloseRequested: { surface.shellRoot.editorOpen = false; surface.shellRoot.forceActiveFocus() }
        onGridRequested: function(columns,rows) { surface.shellRoot.editorResult(Grid.resizeGrid(surface.shellRoot.layoutState,columns,rows)) }
        onSizeRequested: function(width,height) { surface.shellRoot.resizeSelected(width,height) }
        onAddRequested: function(type) {
            if (surface.shellRoot.addHomeItem(type,null)) gridEditor.tab = "element"
        }
        onRemoveRequested: {
            if (surface.shellRoot.widget(surface.shellRoot.selectedId)) surface.shellRoot.editorResult(Grid.remove(surface.shellRoot.layoutState,surface.shellRoot.selectedId))
        }
        onSelectRequested: function(id) { surface.shellRoot.selectedId = id }
        onOptionsRequested: function(options,style) {
            surface.shellRoot.editorResult(Grid.update(surface.shellRoot.layoutState,surface.shellRoot.selectedId,options,style))
        }
    }
    NotesPanel {
        id: notesPanel
        enabled: surface.shellRoot.panel !== "status"
        anchors.fill: parent
        z: 10
        visible: surface.shellRoot.contentPanel === "notes" && surface.shellRoot.contentProgress > 0
        theme: surface.theme
        progress: surface.shellRoot.contentProgress
        originX: surface.shellRoot.panelOriginX
        originY: surface.shellRoot.panelOriginY
        notesText: surface.preferences.notesText
        onEdited: function(value) { surface.preferences.notesText = value }
        onCloseRequested: { surface.shellRoot.panel = ""; surface.shellRoot.forceActiveFocus() }
    }
    LibraryView {
        id: libraryView
        enabled: surface.shellRoot.panel !== "status"
        onPinRequested: function(game) {
            const ok=surface.shellRoot.addHomeItem("game",{gameId:game.id,title:game.title,
                iconUrl:LibraryModel.asset(game.cover_path || game.iconUrl || game.icon_url),
                bannerUrl:LibraryModel.asset(game.hero_path || game.bannerUrl || game.banner_url)})
            libraryView.showToast(ok ? "Añadido al inicio" : "No hay espacio en el inicio.")
        }
        anchors.fill: parent
        z: 12
        theme: surface.theme
        renderScale: surface.shellRoot.uiScale
        frameSettings: surface.frameSettings
        backend: surface.backend
        assetsJson: surface.preferences.libraryAssetsJson
        defaultsJson: surface.preferences.libraryDefaultsJson
        reduceMotion: surface.preferences.reduceMotion
        motionMs: surface.frameSettings.motionMs
        onAssetsEdited: function(json) { surface.preferences.libraryAssetsJson=json }
        visible: surface.shellRoot.contentPanel === "library" && surface.shellRoot.contentProgress > 0
        opacity: surface.shellRoot.contentProgress
        scale: Motion.screenScale(surface.shellRoot.contentProgress,surface.preferences.reduceMotion)
        onCloseRequested: surface.shellRoot.closeHostedApp()
        onManageRequested: function(mode) { surface.shellRoot.openLibraryManager(mode) }
    }
    MediaPopup {
        id: mediaPopup
        enabled: surface.shellRoot.panel !== "status"
        anchors.fill: parent
        z: 16
        theme: surface.theme
        services: surface.services
        rightInset: 24
        progress: surface.shellRoot.contentPanel === "media" ? surface.shellRoot.contentProgress : 0
        visible: surface.shellRoot.contentPanel === "media" && surface.shellRoot.contentProgress > 0
        onCloseRequested: { surface.shellRoot.panel = ""; surface.shellRoot.forceActiveFocus() }
        onAudioSettingsRequested: surface.shellRoot.openSystem("audio")
    }
    SystemCenter {
        id: systemCenter
        hapticService: surface.hapticService
        enabled: surface.shellRoot.panel !== "status"
        anchors.fill: parent
        z: 14
        theme: surface.theme
        backend: surface.backend
        systemData: surface.services
        updates: surface.updates
        shellBackend: surface.shellBackend
        notificationService: surface.shellRoot.notificationService
        sleepLock: surface.lockService
        preferences: surface.preferences
        framePreferences: surface.framePreferences
        frameDockRegistry: surface.frameDockRegistry
        surfaceBackdrop: surface.surfaceBackdrop
        wallpaperSource: surface.wallpaperSource
        wallpaperAvailable: surface.wallpaperAvailable
        previewWallpaperUrl: surface.previewWallpaperUrl
        effectiveScale: Viewport.effectivePercent(surface.shellRoot.width,surface.shellRoot.height,surface.preferences.uiScalePercent)
        fullscreen: surface.fullscreen
        visible: surface.shellRoot.contentPanel === "system" && surface.shellRoot.contentProgress > 0
        opacity: surface.shellRoot.contentProgress
        scale: Motion.screenScale(surface.shellRoot.contentProgress,surface.preferences.reduceMotion)
        onCloseRequested: surface.shellRoot.closeHostedApp()
        onExternalRequested: function(destination) {
            if (destination === "home") { surface.shellRoot.panel=""; surface.shellRoot.forceActiveFocus() }
            else surface.shellRoot.openAction(destination,({}))
        }
        onCommandRequested: function(command,value) { surface.shellRoot.systemCommand(command,value) }
    }
    LibraryManager {
        id: libraryManager
        anchors.fill: parent
        z: 30
        theme: surface.theme
        backend: surface.backend
        reduceMotion: surface.preferences.reduceMotion
        motionMs: surface.frameSettings.motionMs
        visible: surface.shellRoot.libraryManagerOpen
        onCloseRequested: { surface.shellRoot.libraryManagerOpen = false; libraryView.forceActiveFocus() }
    }
    AssetEditor {
        id: librarySettings
        anchors.fill: parent
        z: 40
        theme: surface.theme
        globalMode: true
        reduceMotion: surface.preferences.reduceMotion
        motionMs: surface.frameSettings.motionMs
        onSaved: function(settings) {
            surface.preferences.libraryDefaultsJson=JSON.stringify(settings)
            if (clearOverrides) surface.preferences.libraryAssetsJson="{}"
            else if (applyDisplayToAll)
                surface.preferences.libraryAssetsJson=JSON.stringify(LibraryModel.withoutDisplayOverrides(LibraryModel.readAssets(surface.preferences.libraryAssetsJson)))
            surface.shellRoot.closeLibrarySettings()
        }
        onCancelled: surface.shellRoot.closeLibrarySettings()
    }
    InternalAppHost {
        id: appHost
        anchors.fill: parent
        z: 12
        shellRoot: surface.shellRoot
        theme: surface.theme
        backend: surface.backend
        software: surface.services.software
        preferences: surface.preferences
        frameSettings: surface.frameSettings
        xrayBackdrop: surface.wallpaperSource
        surfaceBackdrop: surface.surfaceBackdrop
        frameDockRegistry: surface.frameDockRegistry
    }
    SessionOverlay {
        id: overlayPreview
        anchors.fill: parent
        z: 30
        theme: surface.theme
        backend: surface.backend
        systemData: surface.services
        reduceMotion: surface.preferences.reduceMotion
        motionMs: surface.frameSettings.motionMs
        visible: surface.shellRoot.gameOverlayOpen && !surface.hasGameLayer
        onCloseRequested: surface.shellRoot.setGameOverlay(false)
        onCaptureRequested: surface.shellRoot.captureFromOverlay()
    }
    Rectangle {
        z: 60
        visible: surface.shellRoot.notice !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: 82; width: noticeText.implicitWidth+36; height: 44; radius: 22
        color: surface.theme.colors.surface_container_high
        Text {
            id: noticeText
            anchors.centerIn: parent; text: surface.shellRoot.notice
            color: surface.theme.colors.on_surface; font.pixelSize: 16
        }
    }
}

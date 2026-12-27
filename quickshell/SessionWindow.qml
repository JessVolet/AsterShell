pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import "./Services/dux"
import "./Common"
import QtQuick
import "./Services/Dconsole"
import "./Services/Input"
import "./Services/System"
import "./Services/Settings"
import "./Services/Artwork"
import "./Services/Updates"
import "./Services/Lock"
import "./Services/Theme"
import QtQuick.Window
import QtQuick.Dialogs as Dialogs
import "./Widgets"
import "./Services/GridLayout.js" as Grid
import "./Services/ElementRegistry.js" as Registry
import "./Services/Viewport.js" as Viewport
import "./Services/NavigationMotion.js" as Motion
import "./Motion/FrameGeometry.js" as FrameGeometry
import "./Modules"
import "./Modules/Home"
import "./Modules/Island"
import "./Modules/Game"
import "./Modules/Library/LibraryModel.js" as LibraryModel

FloatingWindow {
    id: window
    title: "Aster Shell"
    implicitWidth: 1100
    implicitHeight: 619
    color: themeObject.colors.surface

    Theme {
        id: themeObject
        appearance: store.appearance || mode
    }
    DuxBindings {
        id: duxBindings
        theme: themeObject
        preferences: store
    }
    Backend { id: duxBackend }
    StatePanelClient {
        id: statePanel
        baseUrl: Quickshell.env("ASTER_STATE_PANEL_URL") || ""
    }
    SystemData {
        id: servicesData
        simulator: statePanel
        libraryArtOverrides: LibraryModel.readAssets(store.libraryAssetsJson)
        libraryArtDefaults: LibraryModel.readAssets(store.libraryDefaultsJson)
        libraryCovers: LibraryModel.coverArt(dconsole.catalog,libraryArtOverrides,libraryArtDefaults,0)
        libraryCollageUrl: libraryCollage.imageUrl
    }
    LibraryCollage {
        id: libraryCollage
        covers: servicesData.libraryCovers
    }
    SleepLockService {
        id: sleepLock
        simulationMode: statePanel.simulationEnabled
        preferences: store
        theme: themeObject
        onNotice: function(message) { root.notify(message) }
    }
    ShellUpdateMonitor {
        id: updateMonitor
        preferences: store
        onUpdateFound: function(description) { root.notify(description) }
    }
    DconsoleClient { id: dconsole }
    GamepadInput {
        backend: dconsole
        active: !!root.Window.window && root.Window.window.active && (!root.gameOverlayOpen || !dconsole.connected)
        onPressed: function(code) { root.handleGamepad(code) }
    }
    IpcHandler {
        target: "vshell"
        function open() { root.setGameOverlay(true) }
        function close() { root.setGameOverlay(false) }
        function toggle() { root.setGameOverlay(!root.gameOverlayOpen) }
        function capture() { if (root.gameOverlayOpen) root.captureFromOverlay() }
        function library() { root.panel = "library" }
        function detail() {
            root.panel = "library"
            panels.library.action({action:"detail"})
        }
        function settings() { root.openSystem("vshell") }
        function media() { root.openMedia() }
        function lockPreview() { root.lockPreviewOpen = true }
        function status(page: string) { root.openStatus(page || "overview") }
        function edit() { root.setEditing(true) }
        function home() {
            root.lockPreviewOpen = false
            if (root.editing) root.setEditing(false)
            else { root.panel = ""; root.forceActiveFocus() }
        }
        function lock() { sleepLock.lockSession() }
        function state(): string {
            return JSON.stringify({overlay:root.gameOverlayOpen, layer:gameLayerHost.available, connected:dconsole.connected,
                supervisor:duxBackend.connected, locked:sleepLock.locked, panel:root.panel, editing:root.editing,
                detail:panels.library.detailOpen, lockPreview:root.lockPreviewOpen,
                sessionTitle:dconsole.session ? dconsole.session.title : "", overlayBackend:dconsole.overlayAcknowledged})
        }
    }
    GameLayerHost {
        id: gameLayerHost
        owner: window
        theme: themeObject
        backend: dconsole
        systemData: servicesData
        enabledForSession: Quickshell.env("ASTER_GAME_OVERLAY") === "1"
        opened: root.gameOverlayOpen
        reduceMotion: store.reduceMotion
        motionMs: framePrefs.values.motionMs
        uiScalePercent: store.uiScalePercent
        onCloseRequested: root.setGameOverlay(false)
        onCaptureRequested: root.captureFromOverlay()
    }
    Connections {
        target: dconsole
        function onConnectedChanged() {
            if (dconsole.connected && root.gameOverlayOpen)
                dconsole.setOverlayActive(true)
        }
    }
    GameCapture {
        id: gameCapture
        backend: dconsole
        isolated: Quickshell.env("ASTER_ISOLATED_NIRI") === "1"
        captureDirectory: Quickshell.env("ASTER_NIRI_CAPTURE_DIR")
        onNotice: function(message) { root.notify(message) }
    }
    property bool notificationsEnabledAtStartup: false
    Loader {
        id: notificationFeed
        active: window.notificationsEnabledAtStartup
        source: Qt.resolvedUrl("./Services/System/NotificationFeed.qml")
        visible: false
    }
    FramePreferences {
        id: framePrefs
        onValuesChanged: if (store.ready) store.frameJson = JSON.stringify(Object.assign({version:3},values))
    }
    Process { id: launchProcess }

    PaletteController {
        id: paletteController
        preferences: store
        onGenerated: themeObject.reloadPalette()
    }
    Dialogs.FileDialog {
        id: wallpaperPicker
        title: "Elegir fondo"
        nameFilters: ["Imágenes (*.png *.jpg *.jpeg *.webp *.bmp)", "Todos los archivos (*)"]
        onAccepted: {
            store.backgroundUrl = selectedFile.toString()
            store.useWallpaperColors = true
            root.applyPalette(themeObject.mode)
        }
    }

    StateStore {
        id: store
        onReadyChanged: if (ready) {
            window.notificationsEnabledAtStartup = !statePanel.simulationEnabled && (notificationServerEnabled || Quickshell.env("ASTER_NOTIFICATIONS") === "1")
            framePrefs.load(frameJson)
            root.loadLayout()
            const desiredMode = appearance === "light" ? "light" : "dark"
            const source = themeObject.colors.source_color || ""
            const seedChanged = !useWallpaperColors && source.length > 0 && source.toLowerCase() !== themeSeed.toLowerCase()
            if (appearance && (themeObject.mode !== desiredMode || seedChanged))
                root.applyPalette(desiredMode)
        }
    }

    Item {
        id: root
        anchors.fill: parent
        focus: true
        HomeController {
            id: homeController
            shell: root
            settings: store
            systemData: servicesData
            editor: panels.grid
        }
        property alias homeState: homeController.homeState
        readonly property alias layoutState: homeController.layoutState
        readonly property alias widgets: homeController.widgets
        readonly property alias infiniteHome: homeController.infiniteHome
        property real homePanX: 0
        property real homePanY: 0
        property bool shelfFocused: false
        property alias resizing: homeEditor.resizing
        property bool padResizing: false
        property bool padMoving: false
        property alias resizeW: homeEditor.resizeW
        property alias resizeH: homeEditor.resizeH
        property real pageShiftX: 0
        property real pageShiftY: 0
        property alias dragPointerX: homeEditor.dragPointerX
        property alias dragPointerY: homeEditor.dragPointerY
        readonly property real shelfWidth: Math.min(320,stage.width*0.28)
        readonly property var focusedHomeTile: widget(selectedId)
        readonly property var focusedHomeGame: focusedHomeTile && focusedHomeTile.type === "game"
            ? dconsole.catalog.find(function(g) { return String(g.id)===String((root.focusedHomeTile.options || {}).gameId) }) : null
        readonly property var focusedHomeArt: LibraryModel.assetSettings(LibraryModel.readAssets(store.libraryAssetsJson),
            focusedHomeGame,LibraryModel.readAssets(store.libraryDefaultsJson))
        readonly property string focusWallpaperUrl: {
            if (!focusedHomeGame) return focusedHomeTile && focusedHomeTile.type === "game"
                ? ((focusedHomeTile.options || {}).bannerUrl || "") : ""
            return LibraryModel.asset(focusedHomeArt.bg || focusedHomeGame.bgUrl || focusedHomeGame.bg_url ||
                focusedHomeArt.banner || focusedHomeGame.hero_path || focusedHomeGame.bannerUrl)
        }
        readonly property var notificationService: statePanel.simulationEnabled ? statePanel : notificationFeed.item
        property bool lockPreviewOpen: false
        property bool gameOverlayOpen: false
        property string notice: ""
        function notify(message) { notice = message; noticeTimer.restart() }
        Timer { id: noticeTimer; interval: 3500; onTriggered: root.notice = "" }
        GamepadRouter {
            id: gamepadRouter
            shell: root
            targets: ({
                librarySettings: panels.assets, libraryManager: panels.manager,
                libraryView: panels.library, overlayPreview: panels.overlay, lockPreview: panels.lockPreview,
                systemCenter: panels.system, homeShelf: homeSurface.shelf, frameEditor: panels.frame,
                gridEditor: panels.grid, quickShade: statusSurface.shade, mediaPopup: panels.media,
                historyView: panels.history, notesPanel: panels.notes
            })
        }
        function handleGamepad(code) { gamepadRouter.press(code) }
        function setGameOverlay(opened) {
            if (gameOverlayOpen === opened) return
            gameOverlayOpen = opened
            if (dconsole.connected) dconsole.setOverlayActive(opened)
            if (opened) dconsole.request("session.active")
            else forceActiveFocus()
        }
        function captureFromOverlay() {
            setGameOverlay(false)
            gameCapture.request()
        }
        property bool frameEditorOpen: false
        property bool libraryManagerOpen: false
        property bool librarySettingsOpen: false
        function openLibrarySettings() {
            if (panel === "settings") panel=""
            librarySettingsOpen=true
            panels.assets.open(LibraryModel.assetSettings({},null,LibraryModel.readAssets(store.libraryDefaultsJson)),
                LibraryModel.assetSettings({},null))
        }
        function closeLibrarySettings() {
            librarySettingsOpen=false
            if (panel === "library") panels.library.forceActiveFocus()
            else forceActiveFocus()
        }
        function openLibraryManager(mode) {
            if (mode === "settings") { openLibrarySettings(); return }
            libraryManagerOpen = true
            panels.manager.start(mode)
        }
        property bool editorOpen: false
        property string selectedId: "library"
        property bool editing: false
        property string statusPage: "overview"
        property alias panel: panelNavigation.panel
        readonly property alias displayPanel: panelNavigation.displayPanel
        readonly property alias panelProgress: panelNavigation.progress
        readonly property real panelOriginX: panelNavigation.origin.x
        readonly property real panelOriginY: panelNavigation.origin.y
        PanelNavigation {
            id: panelNavigation
            focusWindow: root.Window.window
            fallbackFocus: root
            modal: root.lockPreviewOpen ? "lockPreview" : root.frameEditorOpen ? "frameEditor" :
                root.editorOpen ? "gridEditor" : root.librarySettingsOpen ? "librarySettings" :
                root.libraryManagerOpen ? "libraryManager" : panels.library.assetEditorOpen ? "assetEditor" : ""
            duration: Motion.duration("panel", framePrefs.values.motionMs, store.reduceMotion)
            curve: themeObject.tokens.motion.spatial
            onOpening: function(destination) {
                var w = root.widget(root.selectedId)
                origin = Qt.point(w ? 36 + (w.x+w.w/2)*(root.cellW+root.gap) : 640,
                    w ? 148 + (w.y+w.h/2)*(root.cellH+root.gap) : 360)
            }
        }
        function applyPalette(mode) { paletteController.apply(mode) }
        function setTheme(seed, mode) { paletteController.setTheme(seed, mode) }
        function setMode(appearance) { paletteController.setMode(appearance) }
        readonly property string timeText: servicesData.timeText
        readonly property string dateText: servicesData.dateText
        readonly property var audioSink: servicesData.audioSink
        readonly property bool audioAvailable: servicesData.audioAvailable
        readonly property real volume: servicesData.volume
        readonly property bool muted: servicesData.muted
        function setVolume(value) { servicesData.setVolume(value) }
        function setMuted(value) { servicesData.setMuted(value) }
        readonly property bool hasBattery: servicesData.hasBattery
        readonly property real batteryLevel: servicesData.batteryLevel
        readonly property string batteryText: servicesData.batteryText
        property alias dragId: homeEditor.dragId
        property alias previewX: homeEditor.previewX
        property alias previewY: homeEditor.previewY
        property alias previewValid: homeEditor.previewValid
        // Fit the design to the device, then apply the user's scale within
        // the minimum logical viewport supported by the shell.
        readonly property real uiScale: Viewport.scale(width,height,store.uiScalePercent)
        readonly property real gap: 12
        readonly property int viewColumns: infiniteHome ? homeState.pages[0].layout.columns : layoutState.columns
        readonly property int viewRows: infiniteHome ? homeState.pages[0].layout.rows : layoutState.rows
        readonly property real cellW: (homeSurface.boardWidth-(viewColumns-1)*gap)/viewColumns
        readonly property real cellH: (homeSurface.boardHeight-(viewRows-1)*gap)/viewRows

        Component.onCompleted: if (store.ready) loadLayout()
        function loadLayout() { homeController.loadLayout() }
        function widget(id) { return homeController.widget(id) }
        function saveLayout(next) { return homeController.saveLayout(next) }
        function saveHome(next) { return homeController.saveHome(next) }
        function setHomeMode(mode) { homeController.setHomeMode(mode) }
        function addHomeItem(type, options) { return homeController.addHomeItem(type, options) }
        function editorResult(next) { return homeController.editorResult(next) }
        HomeNavigation {
            id: homeNavigation
            shell: root
            home: homeController
            onPageTransitionRequested: function(dx, dy) {
                root.pageShiftX=Motion.pageShift(dx,homeSurface.boardWidth,store.reduceMotion)
                root.pageShiftY=Motion.pageShift(dy,homeSurface.boardHeight,store.reduceMotion)
                pageTransition.restart()
            }
        }
        function goHomePage(dx,dy) { homeNavigation.goPage(dx,dy) }
        ParallelAnimation {
            id: pageTransition
            NumberAnimation { target: root; property: "pageShiftX"; to: 0; duration: Motion.duration("page",framePrefs.values.motionMs,store.reduceMotion); easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "pageShiftY"; to: 0; duration: Motion.duration("page",framePrefs.values.motionMs,store.reduceMotion); easing.type: Easing.OutCubic }
        }
        function panHome(dx,dy,extend) { homeNavigation.pan(dx,dy,extend) }
        readonly property var missingMeta: ({source:"Modules/Home/Elements/MissingElement.qml",action:""})
        function meta(type) { return Registry.find(servicesData.catalog,type) || missingMeta }
        function setEditing(value) {
            editing = value
            shelfFocused=false; resizing=false; padResizing=false; padMoving=false
            editorOpen = false
            panel = ""
            dragId = ""
            previewValid = false
            root.forceActiveFocus()
        }
        function openMedia() { panel = "media"; panels.media.forceActiveFocus() }
        function openStatus(page) {
            statusPage = page || "overview"
            panel = "status"
            panelNavigation.origin = Qt.point(stage.width-80, 44)
        }
        function openSystem(section) {
            panel="system"
            panels.system.open(section || "general")
        }
        ActionRouter {
            id: actionRouter
            shell: root
            settings: store
            theme: themeObject
            backend: dconsole
            targets: ({
                gridEditor: panels.grid, wallpaperPicker: wallpaperPicker,
                window: window, sleepLock: sleepLock, mediaPopup: panels.media,
                launchProcess: launchProcess
            })
        }
        function systemCommand(command,value) { actionRouter.systemCommand(command,value) }
        function openAction(action,payload) { actionRouter.open(action,payload) }
        function activate(id) {
            const item = widget(id)
            if (!item || editing) return
            selectedId = id
            const info = meta(item.type)
            if (info) openAction((item.options && item.options.action) || info.action,item.options)
        }
        function direction(dx,dy) { homeNavigation.direction(dx,dy) }
        function revealSelected() { homeNavigation.revealSelected() }
        HomeEditController {
            id: homeEditor
            shell: root
            home: homeController
            boardWidth: homeSurface.boardWidth
            boardHeight: homeSurface.boardHeight
        }
        function resizeSelected(w,h) { homeEditor.resizeSelected(w,h) }
        function beginDrag(id,px,py,ox,oy) { homeEditor.beginDrag(id,px,py,ox,oy) }
        function updateDrag(px,py) { homeEditor.updateDrag(px,py) }
        function endDrag(cancelled) { homeEditor.endDrag(cancelled) }
        function updateResize(px,py) { homeEditor.updateResize(px,py) }
        function startResize(id) { homeEditor.startResize(id) }
        function finishResize(cancelled) { homeEditor.finishResize(cancelled) }
        function boardSwipe(dx,dy) { homeNavigation.swipe(dx,dy) }
        function boardWheel(dx,dy) { homeNavigation.wheel(dx,dy) }
        function resetLayout() {
            saveLayout(Grid.fresh())
            selectedId = "library"
            setEditing(false)
        }
        ShellKeyboardRouter {
            id: keyboardRouter
            shell: root
            window: window
            targets: ({
                homeShelf: homeSurface.shelf, systemCenter: panels.system, libraryView: panels.library,
                libraryManager: panels.manager, gridEditor: panels.grid, notesPanel: panels.notes
            })
        }
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
            event.accepted=keyboardRouter.handleKey(event.key)
        }

        Item {
            id: stage
            width: root.width/root.uiScale; height: root.height/root.uiScale
            anchors.centerIn: parent
            scale: root.uiScale

            Item {
                anchors.fill: parent
                Rectangle {
                    anchors.fill: parent
                    color: themeObject.canvasColor
                    z: -2
                }
                FocusWallpaper {
                    id: wallpaper
                    anchors.fill: parent
                    baseUrl: store.backgroundUrl
                    focusUrl: root.displayPanel === "library" ? (panels.library.scene.bg || panels.library.scene.hero || "") : root.focusWallpaperUrl
                    containFocus: root.displayPanel === "library" ? panels.library.scene.bgFit === "contain"
                        : root.focusedHomeArt.bgFit === "contain"
                    focused: store.focusWallpaper && !root.editing &&
                        (root.displayPanel === "" || root.displayPanel === "library") && !root.lockPreviewOpen
                    reduceMotion: store.reduceMotion
                    duration: framePrefs.values.motionMs
                    z: -1.5
                }
                LiquidFrame {
                    anchors.fill: parent
                    theme: themeObject
                    settings: framePrefs.values
                    headerRight: root.displayPanel === "" ?
                        homeSurface.headingRight : 0
                    z: -1
                }
            ShellHeader {
                width: parent.width
                height: 76
                rightLimit: FrameGeometry.statusHeaderBounds(stage.width,framePrefs.values).left
                theme: themeObject
                activePanel: root.panel
                onNavigationRequested: function(destination) {
                    if (root.panel === "system") {
                        panels.system.requestExternal(destination)
                        return
                    }
                    if (destination === "home") root.panel = ""
                    else root.openAction(destination, {})
                }
            }
            HomeSurface {
                id: homeSurface
                shellRoot: root
                theme: themeObject
                preferences: store
                services: servicesData
                backend: dconsole
                glassMode: wallpaper.baseReady || wallpaper.focusAmount > 0
                onEditRequested: function(tab) {
                    panels.grid.tab=tab
                    root.editorOpen=true
                }
            }

            }

            StatusSurface {
                shellRoot: root
                theme: themeObject
                frameSettings: framePrefs.values
                services: servicesData
                backdrop: wallpaper.baseImage
                id: statusSurface
            }
            ShellPanels {
                id: panels
                shellRoot: root
                theme: themeObject
                preferences: store
                services: servicesData
                backend: dconsole
                frameSettings: framePrefs.values
                framePreferences: framePrefs
                lockService: sleepLock
                updates: updateMonitor
                shellBackend: duxBackend
                fullscreen: window.fullscreen
                hasGameLayer: gameLayerHost.available
            }
        }
    }
}

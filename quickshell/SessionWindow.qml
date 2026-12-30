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
import "./Services/Power"
import "./Services/Theme"
import QtQuick.Window
import "./Widgets"
import "./Services/GridLayout.js" as Grid
import "./Services/ElementRegistry.js" as Registry
import "./Services/Viewport.js" as Viewport
import "./Services/NavigationMotion.js" as Motion
import "./Motion/FrameGeometry.js" as FrameGeometry
import "./Motion" as Physics
import "./Modules"
import "./Modules/Home"
import "./Modules/Desktop"
import "./Modules/Island"
import "./Modules/Osd"
import "./Modules/Game"
import "./Modules/Library/LibraryModel.js" as LibraryModel

FloatingWindow {
    id: window
    title: "Aster Shell"
    // Request fullscreen before mapping the launcher. Niri can still
    // determine the output and workspace through its window rules.
    fullscreen: true
    implicitWidth: 1100
    implicitHeight: 619
    color: themeObject.colors.surface

    ClockService {
        id: clockServiceObject
        preferences: store
        onAlarmTriggered: function(id,time) { root.notify("Alarma · "+time+" · Abre Reloj para detenerla") }
        onSoundRequested: if (!alarmSound.running) alarmSound.running=true
    }
    Process {
        id: alarmSound
        command: ["canberra-gtk-play","--id=alarm-clock-elapsed"]
    }

    Theme {
        id: themeObject
        appearance: store.appearance || mode
        reduceMotion: store.reduceMotion
    }
    DuxBindings {
        id: duxBindings
        theme: themeObject
        preferences: store
    }
    Backend { id: duxBackend }
    SoftwareService {
        id: softwareService
        backend: duxBackend
        mutationsAllowed: !dconsole.isolated && !statePanel.simulationEnabled
    }
    StatePanelClient {
        id: statePanel
        baseUrl: Quickshell.env("ASTER_STATE_PANEL_URL") || ""
    }
    SystemData {
        id: servicesData
        software: softwareService
        preferences: store
        simulator: statePanel
        audioPulse: pulseService
        libraryArtOverrides: LibraryModel.readAssets(store.libraryAssetsJson)
        libraryArtDefaults: LibraryModel.readAssets(store.libraryDefaultsJson)
        libraryCovers: LibraryModel.coverArt(dconsole.catalog,libraryArtOverrides,libraryArtDefaults,0)
        libraryCollageUrl: libraryCollage.imageUrl
    }
    DisplayPowerOsdService {
        id: displayPowerOsd
        preferences: store
        suppressed: sleepLock.locked || sleepLock.sleeping || statePanel.simulationEnabled
    }
    VolumeOsdService {
        id: volumeOsd
        systemData: servicesData
        notificationsEnabled: store.volumeOsdEnabled && !sleepLock.locked && !sleepLock.sleeping
        durationMs: store.volumeOsdDurationMs
    }
    AudioPulseService {
        id: pulseService
        enabledByUser: store.audioReactive && !store.reduceMotion && !statePanel.simulationEnabled
        sinkKey: servicesData.audioSink ? servicesData.audioSink.name : ""
        foreground: window.visible && !!root.Window.window && root.Window.window.active && !root.gameOverlayOpen &&
            !dconsole.session && !sleepLock.locked && !sleepLock.sleeping &&
            !servicesData.muted && servicesData.volume > 0
    }
    HapticService {
        id: haptics
        backend: dconsole
        enabled: store.hapticsEnabled
        intensity: store.hapticsIntensity
        foreground: !!root.Window.window && root.Window.window.active &&
            !root.gameOverlayOpen && !dconsole.session && !sleepLock.locked && !sleepLock.sleeping
    }
    LibraryCollage {
        id: libraryCollage
        covers: servicesData.libraryCovers
    }
    PowerTransition {
        id: powerTransition
        preferences: store
        sleeping: sleepLock.sleeping
        isolated: statePanel.simulationEnabled || Quickshell.env("ASTER_ISOLATED_NIRI") === "1"
        onNotice: function(message) { root.notify(message) }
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
        id: controllerInput
        backend: dconsole
        active: !sleepLock.locked && !sleepLock.sleeping && (virtualKeyboard.open ||
            (!!root.Window.window && root.Window.window.active && (!root.gameOverlayOpen || !dconsole.connected)))
        axisNavigationEnabled: !(panels.system.activePage && panels.system.activePage.testingAxes === true)
        onPressed: function(code, repeat) { root.handleGamepad(code, repeat) }
        onButtonChanged: function(code, down) {
            if (store.gamepadDebug && !sleepLock.locked) gamepadDebug.button(code, down)
        }
    }
    IpcHandler {
        target: "vshell"
        function ensureFullscreen(): void { window.fullscreen = true }
        function frameState(): string {
            return JSON.stringify({ fullscreen: window.fullscreen, active: window.active,
                width: window.width, height: window.height,
                launcherFocused: miniOsFrame.launcherFocused,
                miniSurface: miniOsFrame.drawSurface, edgeZone: miniOsFrame.edgeZone,
                frameOpacity: miniOsFrame.effectiveOpacity })
        }
        function open() { root.setGameOverlay(true) }
        function close() { root.setGameOverlay(false) }
        function toggle() { root.setGameOverlay(!root.gameOverlayOpen) }
        function capture() { if (root.gameOverlayOpen) root.captureFromOverlay() }
        function library() { root.openHosted("library") }
        function detail() {
            root.openHosted("library")
            panels.library.action({action:"detail"})
        }
        function settings() { root.openSystem("appearance") }
        // Local navigation entry point for controller integration tests.
        function navigate(code: string) {
            if (["BTN_DPAD_LEFT","BTN_DPAD_RIGHT","BTN_DPAD_UP","BTN_DPAD_DOWN",
                 "BTN_SOUTH","BTN_EAST","BTN_NORTH","BTN_WEST","BTN_TL","BTN_TR"].includes(code))
                root.handleGamepad(code,false)
        }
        function applications() { root.openAction("applications",({})) }
        function software() { root.openAction("software",({})) }
        function recent() { root.openAction("recent",({})) }
        function clock() { root.openAction("clock",({})) }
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
                hostedReady:!!panels.internalApp, softwareBusy:softwareService.busy,
                inputActive:controllerInput.active, lastInput:controllerInput.lastEvent,
                launcherCursor:root.panel === "applications" && panels.internalApp
                    ? (panels.internalApp.cursorTile ? panels.internalApp.cursorTile.launcherEntry.id : "") : "",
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
        function onEventReceived(topic, payload) {
            if (topic === "controller.shortcut" && payload && payload.action === "overlay.notifications"
                    && !sleepLock.locked && !sleepLock.sleeping && !root.gameOverlayOpen)
                root.openStatus("notifications")
        }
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
    Binding {
        target: notificationFeed.item
        property: "quiet"
        value: store.doNotDisturb
        when: !!notificationFeed.item
    }
    Binding {
        target: notificationFeed.item
        property: "rulesJson"
        value: store.notificationRulesJson
        when: !!notificationFeed.item
    }
    FramePreferences {
        id: framePrefs
        onValuesChanged: if (store.ready) store.frameJson = JSON.stringify(Object.assign({version:4},values))
    }
    Process {
        id: launchProcess
        property string launchError: ""
        stderr: SplitParser { onRead: line => launchProcess.launchError = String(line).slice(0,300) }
        onExited: function(code) {
            if (code !== 0) root.notify(launchError || "No se pudo abrir la aplicación. Revisa el espacio Apps y el lanzador.")
            launchError = ""
        }
    }

    PaletteController {
        id: paletteController
        preferences: store
        onGenerated: themeObject.reloadPalette()
        onFailed: root.notify("No se pudo generar la paleta. Revisa Matugen.")
    }
    StateStore {
        id: store
        onReadyChanged: if (ready) {
            window.notificationsEnabledAtStartup = !statePanel.simulationEnabled && (notificationServerEnabled || Quickshell.env("ASTER_NOTIFICATIONS") === "1")
            framePrefs.load(frameJson)
            root.loadLayout()
            const desiredMode = appearance === "light" ? "light" : "dark"
            // Restore the persisted seed even when no generated palette exists yet.
            if (appearance) root.applyPalette(desiredMode)
        }
    }

    Item {
        id: root
    property alias clockService: clockServiceObject
        anchors.fill: parent
        focus: true
        VolumeOsd {
            service: displayPowerOsd
            theme: themeObject
            reduceMotion: store.reduceMotion
            z: 100
        }
        VolumeOsd {
            service: volumeOsd
            theme: themeObject
            reduceMotion: store.reduceMotion
            z: 100
        }
        NotificationPopup {
            service: notificationFeed.item
            theme: themeObject
            reduceMotion: store.reduceMotion
            z: 101
        }
        property string inputMode: "keyboard"
        PointHandler {
            acceptedDevices: PointerDevice.TouchScreen
            target: null
            onActiveChanged: if (active) root.inputMode = "touch"
        }
        PointHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            target: null
            onActiveChanged: if (active) root.inputMode = "mouse"
        }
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
        readonly property real pageShiftX: pageSpringX.value
        readonly property real pageShiftY: pageSpringY.value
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
        function powerAction(action) { powerTransition.request(action) }
        Timer { id: noticeTimer; interval: 3500; onTriggered: root.notice = "" }
        GamepadRouter {
            id: gamepadRouter
            shell: root
            haptics: haptics
            targets: ({
                librarySettings: panels.assets, libraryManager: panels.manager,
                libraryView: panels.library, overlayPreview: panels.overlay, lockPreview: panels.lockPreview,
                systemCenter: panels.system, homeShelf: homeSurface.shelf, frameEditor: panels.frame,
                gridEditor: panels.grid, quickShade: statusSurface.shade, mediaPopup: panels.media,
                legacyShade: statusSurface.legacyShade,
                historyView: panels.history, internalApp: panels.internalApp, notesPanel: panels.notes
            })
        }
        function debugFocus() {
            const modal=wallpaperPicker.visible || editorOpen || frameEditorOpen || librarySettingsOpen ||
                libraryManagerOpen || lockPreviewOpen || panels.library.assetEditorOpen
            if (panel === "" && !editing && !modal) {
                const w=widget(selectedId)
                return {label: w ? ((w.options || {}).title || w.type || String(w.id)) : "Inicio",
                    rect: w ? homeSurface.debugTargetRect(stage) : null}
            }
            if (displayPanel === "status" && statusSurface.shade.open) {
                const shade=statusSurface.shade
                return {label: "Centro de control · "+shade.focusKey, rect: shade.debugTargetRect(stage)}
            }
            if (panel === "applications" && !modal && panels.internalApp && panels.internalApp.cursorTarget) {
                const cursor=panels.internalApp.cursorTarget
                const p=cursor.mapToItem(stage,0,0)
                return {label:"Aplicaciones · "+(cursor.launcherEntry ? cursor.launcherEntry.name : cursor.label || "Control"),
                    rect:Qt.rect(p.x,p.y,cursor.width,cursor.height)}
            }
            if (panel === "library" && !modal) {
                const lib=panels.library
                const label=lib.focusZone === 1 ? "Plataforma "+lib.folderIndex :
                    lib.focusZone === 2 ? "Acción "+lib.actionIndex : (lib.game ? lib.game.title : "Lista")
                return {label: "Biblioteca · "+label, rect: lib.debugTargetRect(stage)}
            }
            const systemNav=!modal && panel === "system" && panels.system.zone === "nav" ? panels.system.navFocusTarget : null
            if (systemNav) {
                const p=systemNav.mapToItem(stage,0,0)
                return {label: "Configuración · "+(systemNav.label || "Sección"),
                    rect: Qt.rect(p.x,p.y,systemNav.width,systemNav.height)}
            }
            const item=root.Window.window ? root.Window.window.activeFocusItem : null
            if (item && item !== root && item !== stage && item.width > 0 && item.height > 0) {
                const p=item.mapToItem(stage,0,0)
                return {label: item.objectName || panel || "Control",
                    rect: Qt.rect(p.x,p.y,item.width,item.height)}
            }
            return {label: panel || "Inicio", rect: null}
        }
        function handleGamepad(code, repeat) {
            root.inputMode = "gamepad"
            if (virtualKeyboard.open) { virtualKeyboard.gamepadPress(code); return }
            const before=store.gamepadDebug && !sleepLock.locked ? debugFocus() : null
            if (wallpaperPicker.visible) wallpaperPicker.gamepadPress(code)
            else gamepadRouter.press(code)
            if (before) Qt.callLater(function() {
                if (store.gamepadDebug && !sleepLock.locked)
                    gamepadDebug.record(code, repeat, before, debugFocus())
            })
        }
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
        readonly property bool musicPlaying: !!servicesData.player && servicesData.player.isPlaying
        onMusicPlayingChanged: if (musicPlaying && aqua) aqua.ripple(0.8,0.18,0.45)
        onSelectedIdChanged: if (aqua && panel === "" && !editing && !lockPreviewOpen) aqua.ripple(0.5,0.5,0.3)
        readonly property int aquaFolderIndex: panels.library.folderIndex
        onAquaFolderIndexChanged: if (aqua && panel === "library") aqua.ripple(0.25,0.3,0.55)
        property bool editing: false
        property string statusPage: "overview"
        property string statusReturnPanel: ""
        property alias panel: panelNavigation.panel
        readonly property alias displayPanel: panelNavigation.displayPanel
        readonly property alias panelProgress: panelNavigation.progress
        // Status is a transient menu over the current screen.
        readonly property string contentPanel: displayPanel === "status" ? statusReturnPanel : displayPanel
        readonly property real contentProgress: displayPanel === "status"
            ? (statusReturnPanel === "" ? 0 : 1) : panelProgress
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
                aqua.ripple(dx > 0 ? 0.9 : dx < 0 ? 0.1 : 0.5,
                    dy > 0 ? 0.9 : dy < 0 ? 0.1 : 0.5,0.65)
                pageSpringX.snapTo(Motion.pageShift(dx,homeSurface.boardWidth,store.reduceMotion))
                pageSpringY.snapTo(Motion.pageShift(dy,homeSurface.boardHeight,store.reduceMotion))
                pageSpringX.retarget(0)
                pageSpringY.retarget(0)
            }
        }
        function goHomePage(dx,dy) { homeNavigation.goPage(dx,dy) }
        Physics.SpatialSpring { id: pageSpringX; reduceMotion: store.reduceMotion }
        Physics.SpatialSpring { id: pageSpringY; reduceMotion: store.reduceMotion }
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
        function openHosted(destination) {
            panelNavigation.openHosted(destination, statusReturnPanel)
            if (statusReturnPanel && panel !== "status") statusReturnPanel = ""
        }
        function closeHostedApp() { panelNavigation.backHosted() }
        function openStatus(page) {
            if (panel !== "status") statusReturnPanel = panel
            statusPage = page || "overview"
            panel = "status"
            panelNavigation.origin = Qt.point(stage.width-80, 44)
        }
        function openStatusInteractive(progress) {
            panelNavigation.interactiveStart = progress
            openStatus("overview")
            panelNavigation.origin = Qt.point(stage.width, 0)
        }
        function closeStatus() {
            const destination=statusReturnPanel
            statusReturnPanel=""
            panel=destination === "status" ? "" : destination
            root.forceActiveFocus()
        }
        function captureQuick() { gameCapture.request() }
        function openSystem(section) {
            if (panel !== "system") openHosted("system")
            panels.system.open(section || "appearance")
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
                quickShade: statusSurface.shade, internalApp: panels.internalApp,
                libraryManager: panels.manager, gridEditor: panels.grid, notesPanel: panels.notes
            })
        }
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
            root.inputMode = "keyboard"
            event.accepted=wallpaperPicker.visible
                ? wallpaperPicker.handleKey(event.key) : keyboardRouter.handleKey(event.key,event.isAutoRepeat)
        }

        Item {
            id: stage
            FrameDockRegistry {
                id: frameDocks
                coordinateSpace: frameSurface
                revision: root.contentProgress
            }
            width: root.width/root.uiScale; height: root.height/root.uiScale
            anchors.centerIn: parent
            scale: root.uiScale

            Item {
                id: shellBackdropLayer
                anchors.fill: parent
                z: -2
                Item {
                    id: frameScene
                    anchors.fill: parent
                    z: -2
                    // The Frame has one stable wallpaper source across apps.
                    WallpaperLayer {
                        id: globalWallpaper
                        anchors.fill: parent
                        baseColor: themeObject.canvasColor
                        baseUrl: store.backgroundUrl
                        reduceMotion: store.reduceMotion
                    }
                    WallpaperLayer {
                        id: wallpaper
                        anchors.fill: parent
                        baseColor: themeObject.canvasColor
                        baseUrl: store.backgroundUrl
                        focusUrl: root.contentPanel === "library" ? (panels.library.scene.bg || panels.library.scene.hero || "") : root.focusWallpaperUrl
                        containFocus: root.contentPanel === "library" ? panels.library.scene.bgFit === "contain"
                            : root.focusedHomeArt.bgFit === "contain"
                        focused: store.focusWallpaper && !root.editing &&
                            (root.contentPanel === "" || root.contentPanel === "library") && !root.lockPreviewOpen
                        reduceMotion: store.reduceMotion
                        duration: framePrefs.values.motionMs
                    }
                    FrameSurface {
                        id: frameSurface
                        anchors.fill: parent
                        docks: frameDocks.surfaces
                        theme: themeObject
                        settings: framePrefs.values
                        wallpaper: globalWallpaper.rawSource
                        headerRight: panels.systemFrameActive ? panels.system.frameHeadingRight :
                            panels.connectedAppHeader ? panels.appHeadingRight :
                            root.contentPanel === "library" && panels.library.frameHeaderActive
                            ? panels.library.frameHeadingRight : homeSurface.headingRight
                        actionsLeft: panels.systemFrameActive ? 0 :
                            panels.connectedAppHeader ? panels.appActionsLeft :
                            root.contentPanel === "library" ? panels.library.frameActionsLeft : 0
                        outlineContour: panels.systemFrameActive || panels.connectedAppHeader || (root.contentPanel === "library" && panels.library.frameHeaderActive)
                    }
                    ContentWallpaper {
                        anchors.fill: parent
                        docks: frameDocks.surfaces
                        settings: framePrefs.values
                        artwork: wallpaper.rawSource
                        headerRight: panels.connectedAppHeader ? panels.appHeadingRight :
                            root.contentPanel === "library" && panels.library.frameHeaderActive
                            ? panels.library.frameHeadingRight : homeSurface.headingRight
                        actionsLeft: panels.connectedAppHeader ? panels.appActionsLeft :
                            root.contentPanel === "library" ? panels.library.frameActionsLeft : 0
                        active: root.contentPanel === "library" && store.focusWallpaper && root.contentProgress > 0
                        opacity: root.contentPanel === "library" && store.focusWallpaper
                            ? root.contentProgress : 0
                    }
                    AquaSurface {
                        id: aqua
                        anchors.fill: parent
                        z: 1
                        tint: themeObject.colors.primary
                        enabledByUser: store.aquaEnabled
                        reduceMotion: store.reduceMotion
                        foreground: !!root.Window.window && root.Window.window.active &&
                            !root.gameOverlayOpen && !dconsole.session && !root.lockPreviewOpen &&
                            !sleepLock.locked && !sleepLock.sleeping &&
                            (root.contentPanel === "" || root.contentPanel === "library")
                    }
                }
                CardBackdrop {
                    anchors.fill: parent
                    docks: frameDocks.surfaces
                    theme: themeObject
                    settings: framePrefs.values
                    backdrop: framePrefs.values.cardXray ? wallpaper.rawSource : frameScene
                    backdropReady: true
                    headerRight: homeSurface.headingRight
                    opacity: panels.systemFrameActive ? 0 : 1 - root.contentProgress
                    z: -1.1
                }
                CardOutline {
                    anchors.fill: parent
                    docks: frameDocks.surfaces
                    theme: themeObject
                    settings: framePrefs.values
                    headerRight: homeSurface.headingRight
                    opacity: panels.systemFrameActive ? 0 : 1 - root.contentProgress
                    z: -1
                }
            }
            TapHandler {
                acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Mouse
                enabled: aqua.allowed
                onTapped: function(point) {
                    aqua.ripple(point.position.x/Math.max(1,stage.width),
                        point.position.y/Math.max(1,stage.height),0.55)
                }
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
                surfaceBackdrop: shellBackdropLayer
                xrayBackdrop: wallpaper
                frameSettings: framePrefs.values
                onEditRequested: function(tab) {
                    panels.grid.tab=tab
                    root.editorOpen=true
                }
            }

            StatusSurface {
                shellRoot: root
                theme: themeObject
                frameSettings: framePrefs.values
                services: servicesData
                preferences: store
                backdrop: wallpaper
                frameDockRegistry: frameDocks
                id: statusSurface
                z: root.displayPanel === "status" && !root.lockPreviewOpen &&
                    !root.editorOpen && !root.frameEditorOpen ? 13 : 12
            }
            ShellPanels {
                id: panels
                hapticService: haptics
                wallpaperSource: wallpaper
                surfaceBackdrop: shellBackdropLayer
                frameDockRegistry: frameDocks
                wallpaperAvailable: wallpaper.baseReady || wallpaper.focusAmount > 0
                previewWallpaperUrl: store.focusWallpaper ? root.focusWallpaperUrl : ""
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
            GamepadDebugOverlay {
                id: gamepadDebug
                anchors.fill: parent
                z: 1000
                visible: store.gamepadDebug && !sleepLock.locked && !sleepLock.sleeping && !root.gameOverlayOpen
                reduceMotion: store.reduceMotion
                theme: themeObject
            }
            WallpaperPicker {
                id: wallpaperPicker
                anchors.fill: parent
                z: 100
                theme: themeObject
                onAccepted: {
                    store.backgroundUrl = selectedFile.toString()
                    store.useWallpaperColors = true
                    root.applyPalette(themeObject.mode)
                    root.forceActiveFocus()
                }
                onRejected: root.forceActiveFocus()
            }
        }
    }
    Variants {
        model: Quickshell.screens
        PowerCurtain {
            required property var modelData
            output: modelData
            transition: powerTransition
            theme: themeObject
        }
    }
    // One background surface per output, independent of the launcher visibility.
    Variants {
        model: Quickshell.screens
        DesktopWallpaper {
            required property var modelData
            output: modelData
            preferences: store
            fallbackColor: themeObject.canvasColor
        }
    }
    ExternalIslandWindow {
        id: externalIsland
        shellRoot: root
        theme: themeObject
        services: servicesData
        preferences: store
        frameSettings: framePrefs.values
        notificationService: root.notificationService
        miniFrameDocked: store.miniFrameEnabled
        miniFrameThickness: store.miniFrameThickness
        launcherFocused: !!root.Window.window && root.Window.window.active
        locked: sleepLock.locked || sleepLock.sleeping
    }
    WindowActionsWindow {
        id: windowActions
        theme: themeObject
        preferences: store
        miniFrameDocked: store.miniFrameEnabled
        miniFrameThickness: store.miniFrameThickness
        launcherFocused: !!root.Window.window && root.Window.window.active
        locked: sleepLock.locked || sleepLock.sleeping
        onKeyboardRequested: virtualKeyboard.toggle()
    }
    MiniOsFrameWindow {
        id: miniOsFrame
        theme: themeObject
        preferences: store
        frameSettings: framePrefs.values
        userEnabled: store.miniFrameEnabled
        wallpaperUrl: store.backgroundUrl
        wallpaperBaseColor: themeObject.canvasColor
        borderThickness: store.miniFrameThickness
        cornerRadius: store.miniFrameRadius
        frameOpacity: store.miniFrameOpacity / 100
        islandProgress: externalIsland.revealProgress
        islandRect: externalIsland.islandRect
        actionsProgress: windowActions.revealProgress
        actionsRect: windowActions.actionsRect
        launcherFocused: !!root.Window.window && root.Window.window.active
        locked: sleepLock.locked || sleepLock.sleeping
    }
    VirtualKeyboardWindow {
        id: virtualKeyboard
        theme: themeObject
        preferences: store
        locked: sleepLock.locked || sleepLock.sleeping
    }
}

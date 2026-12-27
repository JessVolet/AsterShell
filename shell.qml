pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Window
import QtQuick.Dialogs as Dialogs
import "components"
import "system/GridLayout.js" as Grid
import "system/HomeLayout.js" as Home
import "system/ElementRegistry.js" as Registry
import "system/GamepadFocus.js" as PadFocus
import "system/Viewport.js" as Viewport
import "system/NavigationMotion.js" as Motion
import "system"
import "menus"
import "menus/LibraryModel.js" as LibraryModel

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
    SystemData {
        id: servicesData
        libraryCovers: LibraryModel.coverArt(dconsole.catalog,LibraryModel.readAssets(store.libraryAssetsJson),
            LibraryModel.readAssets(store.libraryDefaultsJson),36)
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
        function state(): string {
            return JSON.stringify({overlay:root.gameOverlayOpen, layer:!!window.gameLayer, connected:dconsole.connected})
        }
    }
    property var gameLayer: null
    Component.onCompleted: {
        Quickshell.watchFiles = Quickshell.env("ASTER_WATCH") === "1"
        if (Quickshell.env("ASTER_GAME_OVERLAY") === "1") {
            const component = Qt.createComponent(Qt.resolvedUrl("menus/GameOverlayWindow.qml"))
            if (component.status === Component.Ready)
                gameLayer = component.createObject(window, {
                    theme:themeObject, backend:dconsole, systemData:servicesData,
                    reduceMotion:Qt.binding(function() { return store.reduceMotion }),
                    motionMs:Qt.binding(function() { return framePrefs.values.motionMs }),
                    uiScalePercent:Qt.binding(function() { return store.uiScalePercent }),
                    opened:Qt.binding(function() { return root.gameOverlayOpen })
                })
            if (!gameLayer) console.warn("Aster: overlay Wayland:", component.errorString())
        }
    }
    Connections {
        target: window.gameLayer
        function onCloseRequested() { root.setGameOverlay(false) }
        function onCaptureRequested() { root.captureFromOverlay() }
    }
    Connections {
        target: dconsole
        function onConnectedChanged() {
            if (dconsole.connected && root.gameOverlayOpen)
                dconsole.setOverlayActive(true)
        }
        function onCompleted(action, data, error) {
            if (action === "capture.screenshot")
                root.notify(error || "Captura guardada")
            if (action === "compositor.state" && root.capturePending) {
                root.capturePending = false
                const game = !error && data && data.windows
                    ? data.windows.find(function(w) { return w.is_active_game && w.id }) : null
                if (game) root.captureGameWindow(game.id)
                else root.notify(error || "No hay una ventana de juego registrada para capturar.")
            }
        }
    }
    Timer {
        id: captureDelay
        interval: 500
        onTriggered: {
            if (Quickshell.env("ASTER_ISOLATED_NIRI") === "1") {
                if (!dconsole.connected) { root.notify("Dconsole no está conectado."); return }
                root.capturePending = true
                dconsole.request("compositor.state")
            } else dconsole.request("capture.screenshot")
        }
    }
    Process {
        id: isolatedCapture
        stderr: StdioCollector {
            onStreamFinished: if (text.trim()) console.warn("Aster: captura niri:", text.trim())
        }
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            root.notify(exitCode === 0 ? "Captura guardada en la sesión de prueba" : "No se pudo guardar la captura")
        }
        // qmllint enable signal-handler-parameters
    }
    Loader {
        id: notificationFeed
        active: Quickshell.env("ASTER_NOTIFICATIONS") === "1"
        source: Qt.resolvedUrl("system/NotificationFeed.qml")
        visible: false
    }
    FramePreferences {
        id: framePrefs
        onValuesChanged: if (store.ready) store.frameJson = JSON.stringify(Object.assign({version:3},values))
    }
    Process { id: launchProcess }

    Process {
        id: themeProcess
        stderr: StdioCollector {
            onStreamFinished: if (text.trim().length) console.warn("Aster: Matugen:", text.trim())
        }
        onRunningChanged: if (!running && root.pendingPaletteMode !== "") {
            const mode = root.pendingPaletteMode
            root.pendingPaletteMode = ""
            Qt.callLater(function() { root.applyPalette(mode) })
        }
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
        property var homeState: Home.initial(Grid.fresh())
        readonly property var layoutState: Home.current(homeState)
        readonly property var widgets: layoutState.items
        readonly property bool infiniteHome: homeState.mode === "infinite"
        property real homePanX: 0
        property real homePanY: 0
        property bool shelfFocused: false
        property bool resizing: false
        property bool padResizing: false
        property bool padMoving: false
        property int resizeW: 1
        property int resizeH: 1
        property real swipeX: 0
        property real swipeY: 0
        property real pageShiftX: 0
        property real pageShiftY: 0
        property real pageReveal: 1
        property real wheelStamp: 0
        property real dragPointerX: 0
        property real dragPointerY: 0
        readonly property real shelfWidth: Math.min(320,stage.width*0.28)
        readonly property var focusedHomeTile: widget(selectedId)
        readonly property var focusedHomeGame: focusedHomeTile && focusedHomeTile.type === "game"
            ? dconsole.catalog.find(function(g) { return String(g.id)===String((root.focusedHomeTile.options || {}).gameId) }) : null
        readonly property string focusWallpaperUrl: {
            if (!focusedHomeGame) return focusedHomeTile && focusedHomeTile.type === "game"
                ? ((focusedHomeTile.options || {}).bannerUrl || "") : ""
            const settings=LibraryModel.assetSettings(LibraryModel.readAssets(store.libraryAssetsJson),
                focusedHomeGame,LibraryModel.readAssets(store.libraryDefaultsJson))
            return LibraryModel.asset(settings.bg || focusedHomeGame.bgUrl || focusedHomeGame.bg_url ||
                focusedHomeGame.hero_path || focusedHomeGame.bannerUrl)
        }
        readonly property var notificationService: notificationFeed.item
        property bool lockPreviewOpen: false
        property bool gameOverlayOpen: false
        property bool capturePending: false
        function captureGameWindow(id) {
            const dir = Quickshell.env("ASTER_NIRI_CAPTURE_DIR")
            if (!dir || isolatedCapture.running || !/^[0-9]+$/.test(String(id))) return
            isolatedCapture.command = ["niri", "msg", "action", "screenshot-window",
                "--id", String(id), "--path", dir + "/capture-" + Date.now() + ".png"]
            isolatedCapture.running = true
        }
        property string notice: ""
        function notify(message) { notice = message; noticeTimer.restart() }
        Timer { id: noticeTimer; interval: 3500; onTriggered: root.notice = "" }
        function handleGamepad(code) {
            if (librarySettingsOpen) { librarySettings.gamepadPress(code); return }
            if (libraryManagerOpen) { libraryManager.gamepadPress(code); return }
            if (libraryView.assetEditorOpen) { libraryView.assetGamepadPress(code); return }
            if (gameOverlayOpen) { overlayPreview.navigate(code); return }
            if (lockPreviewOpen && !lockPreview.gamepadScope) { lockPreview.gamepadPress(code); return }
            if (panel === "system" && !frameEditorOpen && !editorOpen) { systemCenter.gamepadPress(code); return }
            const directions = {BTN_DPAD_LEFT:[-1,0], BTN_DPAD_RIGHT:[1,0], BTN_DPAD_UP:[0,-1], BTN_DPAD_DOWN:[0,1]}
            const delta = directions[code]
            if (code === "BTN_EAST") {
                if (lockPreviewOpen) lockPreview.gamepadPress(code)
                else if (frameEditorOpen) frameEditorOpen = false
                else if (editorOpen) editorOpen = false
                else if (padResizing) { finishResize(true); padResizing=false }
                else if (editing && shelfFocused) shelfFocused=false
                else if (panel === "library" && libraryView.selected) {
                    libraryView.back(); libraryView.forceActiveFocus(); return
                }
                else if (panel !== "") panel = ""
                else if (editing) setEditing(false)
                forceActiveFocus()
                return
            }
            if (lockPreviewOpen && code === "BTN_NORTH") { lockPreview.gamepadPress(code); return }
            if (!lockPreviewOpen && !editorOpen && !frameEditorOpen && panel === "") {
                if (editing && code === "BTN_WEST") {
                    shelfFocused=!shelfFocused
                    if (shelfFocused) PadFocus.move(homeShelf,0,1)
                    else forceActiveFocus()
                    return
                }
                if (editing && shelfFocused) {
                    if (delta) PadFocus.move(homeShelf,delta[0],delta[1])
                    else if (code === "BTN_SOUTH") PadFocus.activate(homeShelf)
                    return
                }
                if (editing && code === "BTN_NORTH") {
                    if (padResizing) { finishResize(false); padResizing=false }
                    else { startResize(selectedId); padResizing=true }
                    return
                }
                if (editing && code === "BTN_START") { padMoving=!padMoving; return }
                if (editing && code === "BTN_SOUTH") {
                    if (padResizing) { finishResize(false); padResizing=false }
                    else { gridEditor.tab="element"; editorOpen=true }
                    return
                }
                if (delta) direction(delta[0], delta[1])
                else if (code === "BTN_SOUTH") activate(selectedId)
                else if (code === "BTN_NORTH") openStatus()
                else if (code === "BTN_WEST") setEditing(true)
                else if (code === "BTN_START") setGameOverlay(true)
                return
            }
            if (panel === "library" && !editorOpen && !frameEditorOpen) {
                if (delta) libraryView.gamepadMove(delta[0], delta[1])
                else if (code === "BTN_SOUTH") libraryView.gamepadAccept()
                else if (code === "BTN_WEST" && libraryView.selected) libraryView.favorite()
                else if (code === "BTN_NORTH" && libraryView.selected) libraryView.editAssets()
                else if (code === "BTN_NORTH" && !libraryView.selected) openLibraryManager("add")
                return
            }
            const scope = lockPreviewOpen ? lockPreview.gamepadScope :
                frameEditorOpen ? frameEditor : editorOpen ? gridEditor :
                panel === "status" ? quickShade : panel === "media" ? mediaPopup : panel === "library" ? libraryView :
                panel === "recent" ? historyView : detailFrame
            if (!scope) return
            if (delta) {
                if (delta[0] && PadFocus.adjust(scope, delta[0])) return
                PadFocus.move(scope, delta[0], delta[1])
            } else if (code === "BTN_SOUTH") PadFocus.activate(scope)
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
            captureDelay.restart()
        }
        property bool frameEditorOpen: false
        property bool libraryManagerOpen: false
        property bool librarySettingsOpen: false
        function openLibrarySettings() {
            if (panel === "settings") panel=""
            librarySettingsOpen=true
            librarySettings.open(LibraryModel.assetSettings({},null,LibraryModel.readAssets(store.libraryDefaultsJson)),
                LibraryModel.assetSettings({},null))
        }
        function closeLibrarySettings() {
            librarySettingsOpen=false
            if (panel === "library") libraryView.forceActiveFocus()
            else forceActiveFocus()
        }
        function openLibraryManager(mode) {
            if (mode === "settings") { openLibrarySettings(); return }
            libraryManagerOpen = true
            libraryManager.start(mode)
        }
        property bool editorOpen: false
        property string selectedId: "library"
        property bool editing: false
        property string pendingPaletteMode: ""
        property string statusPage: "overview"
        property string panel: ""
        property string displayPanel: ""
        property real panelProgress: 0
        property real panelOriginX: 640
        property real panelOriginY: 360
        onPanelChanged: {
            if (panel !== "") {
                if (displayPanel !== "" && displayPanel !== panel) panelProgress=0
                displayPanel = panel
                var w = widget(selectedId)
                panelOriginX = w ? 36 + (w.x+w.w/2)*(cellW+gap) : 640
                panelOriginY = w ? 148 + (w.y+w.h/2)*(cellH+gap) : 360
                panelAnimation.to = 1
            } else panelAnimation.to = 0
            panelAnimation.restart()
        }
        NumberAnimation {
            id: panelAnimation
            target: root; property: "panelProgress"; duration: Motion.duration("panel",framePrefs.values.motionMs,store.reduceMotion); easing.type: Easing.BezierSpline; easing.bezierCurve: themeObject.tokens.motion.spatial
            onFinished: if (root.panel === "") root.displayPanel = ""
        }
        function applyPalette(mode) {
            if (themeProcess.running) {
                pendingPaletteMode = mode
                return
            }
            var script = decodeURIComponent(Qt.resolvedUrl("theme/generate.py").toString().replace(/^file:\/\//,""))
            var source = store.useWallpaperColors && store.backgroundUrl
                ? ["--image", decodeURIComponent(store.backgroundUrl.replace(/^file:\/\//,""))]
                : ["--color", store.themeSeed]
            themeProcess.command = ["python3", script].concat(source, ["--mode", mode])
            themeProcess.running = true
        }
        function setTheme(seed, mode) {
            store.themeSeed = seed
            store.useWallpaperColors = false
            applyPalette(mode)
        }
        function setMode(appearance) {
            store.appearance = appearance
            applyPalette(appearance === "light" ? "light" : "dark")
        }
        readonly property string timeText: servicesData.timeText
        readonly property string dateText: servicesData.dateText
        readonly property var audioSink: servicesData.audioSink
        readonly property bool audioAvailable: servicesData.audioAvailable
        readonly property real volume: servicesData.volume
        readonly property bool muted: servicesData.muted
        function setVolume(value) { servicesData.setVolume(value) }
        readonly property bool hasBattery: servicesData.hasBattery
        readonly property real batteryLevel: servicesData.batteryLevel
        readonly property string batteryText: servicesData.batteryText
        property string dragId: ""
        property real dragOffsetX: 0
        property real dragOffsetY: 0
        property int previewX: -1
        property int previewY: -1
        property bool previewValid: false
        // Fit the design to the device, then apply the user's scale within
        // the minimum logical viewport supported by the shell.
        readonly property real uiScale: Viewport.scale(width,height,store.uiScalePercent)
        readonly property real gap: 12
        readonly property int viewColumns: infiniteHome ? homeState.pages[0].layout.columns : layoutState.columns
        readonly property int viewRows: infiniteHome ? homeState.pages[0].layout.rows : layoutState.rows
        readonly property real cellW: (board.width-(viewColumns-1)*gap)/viewColumns
        readonly property real cellH: (board.height-(viewRows-1)*gap)/viewRows

        function loadLayout() {
            homeState = Home.restore(store.layoutJson,servicesData.catalog)
            if (!widget(selectedId)) selectedId = widgets.length ? widgets[0].id : ""
        }
        Component.onCompleted: if (store.ready) loadLayout()
        function widget(id) {
            return widgets.find(function(w) { return w.id === id }) || null
        }
        function saveLayout(next) {
            if (!next || !Grid.valid(next,servicesData.catalog)) return false
            return saveHome(Home.replace(homeState,next,servicesData.catalog))
        }
        function saveHome(next) {
            if (!next) return false
            homeState = next
            store.layoutJson = JSON.stringify(next)
            if (!widget(selectedId)) selectedId = widgets.length ? widgets[0].id : ""
            return true
        }
        function setHomeMode(mode) {
            if (!saveHome(Home.mode(homeState,mode))) {
                notify("Las páginas exceden el tamaño del lienzo.")
                return
            }
            homePanX=0; homePanY=0; resizing=false
        }
        function goHomePage(dx,dy) {
            if (infiniteHome) { panHome(dx*viewColumns,dy*viewRows,editing); return }
            const next=Home.go(homeState,homeState.pageX+dx,homeState.pageY+dy,editing)
            if (next && (next.pageX !== homeState.pageX || next.pageY !== homeState.pageY) && saveHome(next)) {
                homePanX=0; homePanY=0
                pageShiftX=Motion.pageShift(dx,board.width,store.reduceMotion)
                pageShiftY=Motion.pageShift(dy,board.height,store.reduceMotion)
                pageReveal=store.reduceMotion ? 1 : 0.65
                pageTransition.restart()
            }
        }
        ParallelAnimation {
            id: pageTransition
            NumberAnimation { target: root; property: "pageShiftX"; to: 0; duration: Motion.duration("page",framePrefs.values.motionMs,store.reduceMotion); easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "pageShiftY"; to: 0; duration: Motion.duration("page",framePrefs.values.motionMs,store.reduceMotion); easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "pageReveal"; to: 1; duration: Motion.duration("page",framePrefs.values.motionMs,store.reduceMotion); easing.type: Easing.OutCubic }
        }
        function panHome(dx,dy,extend) {
            if (!infiniteHome) return
            let maxX=Math.max(0,layoutState.columns-viewColumns)
            let maxY=Math.max(0,layoutState.rows-viewRows)
            if (extend && ((dx>0 && homePanX+dx>maxX) || (dy>0 && homePanY+dy>maxY))) {
                const grown=Home.grow(layoutState,
                    Math.ceil(homePanX+dx+viewColumns),Math.ceil(homePanY+dy+viewRows))
                if (grown) { saveLayout(grown); maxX=grown.columns-viewColumns; maxY=grown.rows-viewRows }
            }
            homePanX=Math.max(0,Math.min(maxX,homePanX+dx))
            homePanY=Math.max(0,Math.min(maxY,homePanY+dy))
        }
        function addHomeItem(type,options) {
            let next=infiniteHome ? Home.addWorld(layoutState,type,servicesData.catalog,homePanX,homePanY)
                                  : Grid.add(layoutState,type,servicesData.catalog)
            if (!next) {
                gridEditor.errorText="No hay espacio disponible en esta página."
                notify(gridEditor.errorText)
                return false
            }
            const added=next.items[next.items.length-1]
            if (options) next=Grid.update(next,added.id,options,added.style)
            if (!saveLayout(next)) return false
            selectedId=added.id
            if (infiniteHome) {
                homePanX=Math.max(0,Math.min(next.columns-viewColumns,added.x))
                homePanY=Math.max(0,Math.min(next.rows-viewRows,added.y))
            }
            gridEditor.errorText=""
            return true
        }
        function editorResult(next) {
            if (!saveLayout(next)) {
                gridEditor.errorText = "No hay espacio para ese cambio. Amplía la cuadrícula o libera espacio."
                return false
            }
            gridEditor.errorText = ""
            return true
        }
        readonly property var missingMeta: ({source:"elements/MissingElement.qml",action:""})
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
        function openStatus(page) {
            statusPage = page || "overview"
            panel = "status"
            panelOriginX = stage.width-80
            panelOriginY = 44
        }
        function openSystem(section) {
            panel="system"
            systemCenter.open(section || "general")
        }
        function systemCommand(command,value) {
            switch (command) {
            case "mode": setMode(value); break
            case "theme": setTheme(value,themeObject.mode); break
            case "wallpaper": wallpaperPicker.open(); break
            case "wallpaperColors": store.useWallpaperColors=value; applyPalette(themeObject.mode); break
            case "clearWallpaper": store.backgroundUrl=""; store.useWallpaperColors=false; applyPalette(themeObject.mode); break
            case "fullscreen": window.fullscreen=!window.fullscreen; break
            case "frame": panel=""; frameEditorOpen=true; break
            case "home": setEditing(true); break
            case "lock": panel=""; lockPreviewOpen=true; break
            case "libraryAssets": openLibrarySettings(); break
            case "library": panel="library"; break
            }
        }
        function openAction(action, payload) {
            if (!action) return
            if (action === "settings") { openSystem("general"); return }
            if (action === "audio") { openSystem("audio"); return }
            if (action === "connections") { openSystem("network"); return }
            if (action === "battery") { openSystem("power"); return }
            if (action === "vault") { openSystem("vault"); return }
            if (action === "layout") { openSystem("appearance"); return }
            if (action === "configure") {
                setEditing(true); editorOpen = true; gridEditor.tab = "element"; return
            }
            if (action === "status") { openStatus(); return }
            if (action === "media") { panel="media"; mediaPopup.forceActiveFocus(); return }
            if (action === "launchGame") {
                const game=dconsole.catalog.find(function(g) { return String(g.id)===String(payload.gameId) })
                const error=dconsole.launchGame(game)
                if (error) notify(error)
                return
            }
            if (action === "battery" || action === "calendar") { openStatus(action); return }
            if (action === "launch") {
                if (dconsole.isolated) {
                    notify("En la sesión aislada, abre juegos desde la biblioteca de Dconsole.")
                    return
                }
                const app = payload && payload.desktopId ? String(payload.desktopId) : ""
                if (/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(app)) {
                    launchProcess.command = ["gtk-launch",app]
                    launchProcess.running = true
                } else { setEditing(true); editorOpen = true; gridEditor.tab = "element" }
                return
            }
            if (action === "photos" || action === "friends") {
                setEditing(true); editorOpen = true; gridEditor.tab = "element"; return
            }
            panel = action
        }
        function activate(id) {
            const item = widget(id)
            if (!item || editing) return
            selectedId = id
            const info = meta(item.type)
            if (info) openAction((item.options && item.options.action) || info.action,item.options)
        }
        function direction(dx,dy) {
            if (panel !== "" || editorOpen) return
            const w = widget(selectedId)
            if (!w) { if (!editing) goHomePage(dx,dy); return }
            if (editing && resizing) {
                resizeW=Math.max(1,Math.min(infiniteHome ? Math.min(20,Home.WORLD_LIMIT-w.x) : layoutState.columns-w.x,resizeW+dx))
                resizeH=Math.max(1,Math.min(infiniteHome ? Math.min(20,Home.WORLD_LIMIT-w.y) : layoutState.rows-w.y,resizeH+dy))
            } else if (editing && padMoving) {
                const next=infiniteHome ? Home.changeWorld(layoutState,w.id,w.x+dx,w.y+dy,w.w,w.h)
                                        : Grid.change(layoutState,w.id,w.x+dx,w.y+dy,w.w,w.h)
                saveLayout(next)
                revealSelected()
            } else if (editing) {
                selectedId=Grid.neighbor(widgets,selectedId,dx,dy)
                revealSelected()
            } else {
                const next=Grid.neighbor(widgets,selectedId,dx,dy)
                if (next===selectedId) goHomePage(dx,dy)
                else { selectedId=next; revealSelected() }
            }
        }
        function revealSelected() {
            if (!infiniteHome) return
            const w=widget(selectedId)
            if (!w) return
            homePanX=Math.max(0,Math.min(layoutState.columns-viewColumns,
                w.x<homePanX ? w.x : w.x+w.w>homePanX+viewColumns ? w.x+w.w-viewColumns : homePanX))
            homePanY=Math.max(0,Math.min(layoutState.rows-viewRows,
                w.y<homePanY ? w.y : w.y+w.h>homePanY+viewRows ? w.y+w.h-viewRows : homePanY))
        }
        function resizeSelected(w,h) {
            const item = widget(selectedId)
            if (!item) return
            const x = infiniteHome ? item.x : Math.min(item.x,layoutState.columns-w)
            const y = infiniteHome ? item.y : Math.min(item.y,layoutState.rows-h)
            if (!editorResult(infiniteHome ? Home.changeWorld(layoutState,item.id,x,y,w,h)
                                           : Grid.change(layoutState,item.id,x,y,w,h)))
                notify("Ese tamaño no cabe en la cuadrícula.")
        }
        function beginDrag(id, px, py, ox, oy) {
            selectedId = id
            dragId = id
            dragOffsetX = ox
            dragOffsetY = oy
            previewValid = false
        }
        function updateDrag(px,py) {
            var w = widget(dragId)
            if (!w) return
            dragPointerX=px; dragPointerY=py
            previewX = Math.max(0,Math.min((infiniteHome ? Home.WORLD_LIMIT : layoutState.columns)-w.w,Math.round((px-dragOffsetX)/(cellW+gap)+homePanX)))
            previewY = Math.max(0,Math.min((infiniteHome ? Home.WORLD_LIMIT : layoutState.rows)-w.h,Math.round((py-dragOffsetY)/(cellH+gap)+homePanY)))
            previewValid = infiniteHome ? true : Grid.change(layoutState,dragId,previewX,previewY,w.w,w.h) !== null
        }
        function endDrag(cancelled) {
            const w = widget(dragId)
            if (!cancelled && w && previewValid)
                saveLayout(infiniteHome ? Home.changeWorld(layoutState,dragId,previewX,previewY,w.w,w.h)
                                        : Grid.change(layoutState,dragId,previewX,previewY,w.w,w.h))
            dragId = ""
            previewValid = false
        }
        function updateResize(px,py) {
            const w=widget(selectedId)
            if (!w) return
            resizeW=Math.max(1,Math.min((infiniteHome ? Home.WORLD_LIMIT : layoutState.columns)-w.x,
                Math.round((px/(cellW+gap)+homePanX)-w.x)))
            resizeH=Math.max(1,Math.min((infiniteHome ? Home.WORLD_LIMIT : layoutState.rows)-w.y,
                Math.round((py/(cellH+gap)+homePanY)-w.y)))
        }
        function startResize(id) {
            selectedId=id
            padMoving=false
            const w=widget(id)
            if (w) { resizeW=w.w; resizeH=w.h; resizing=true }
        }
        function finishResize(cancelled) {
            if (!cancelled && resizing) resizeSelected(resizeW,resizeH)
            resizing=false
        }
        function boardSwipe(dx,dy) {
            if (infiniteHome) {
                panHome(-dx/(cellW+gap),-dy/(cellH+gap),true)
                return
            }
            swipeX+=dx; swipeY+=dy
            if (Math.max(Math.abs(swipeX),Math.abs(swipeY))>55) {
                const horizontal=Math.abs(swipeX)>Math.abs(swipeY)
                if (Date.now()-wheelStamp>450) {
                    goHomePage(horizontal ? (swipeX<0 ? 1 : -1) : 0,
                               horizontal ? 0 : (swipeY<0 ? 1 : -1))
                    wheelStamp=Date.now()
                }
                swipeX=0; swipeY=0
            }
        }
        function boardWheel(dx,dy) {
            if (infiniteHome) {
                panHome(dx/(cellW+gap),dy/(cellH+gap),true)
            } else if (Date.now()-wheelStamp>300) {
                goHomePage(dx ? (dx>0 ? 1 : -1) : 0,dx ? 0 : (dy>0 ? 1 : -1))
                wheelStamp=Date.now()
            }
        }
        Timer {
            interval: 30; repeat: true
            running: root.infiniteHome && root.dragId !== ""
            onTriggered: {
                const dx=root.dragPointerX<24 ? -0.12 : root.dragPointerX>board.width-24 ? 0.12 : 0
                const dy=root.dragPointerY<24 ? -0.12 : root.dragPointerY>board.height-24 ? 0.12 : 0
                if (dx || dy) {
                    root.panHome(dx,dy,true)
                    root.updateDrag(root.dragPointerX,root.dragPointerY)
                }
            }
        }
        function resetLayout() {
            saveLayout(Grid.fresh())
            selectedId = "library"
            setEditing(false)
        }
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
            if (editing && homeShelf.searchFocused && event.key !== Qt.Key_Escape && event.key !== Qt.Key_Tab) {
                event.accepted=false
                return
            }
            if (panel === "system" && !librarySettingsOpen && !libraryManagerOpen && !libraryView.assetEditorOpen) {
                event.accepted=systemCenter.handleKey(event.key)
                return
            }
            if (librarySettingsOpen) { event.accepted=false; return }
            if (libraryView.assetEditorOpen) { event.accepted=false; return }
            if (libraryManagerOpen) {
                if (event.key === Qt.Key_Escape) { libraryManager.back(); event.accepted = true }
                else event.accepted = false
                return
            }
            if (lockPreviewOpen) { event.accepted = false; return }
            if (frameEditorOpen) {
                if (event.key === Qt.Key_Escape) { frameEditorOpen = false; forceActiveFocus(); event.accepted = true }
                else event.accepted = false
                return
            }
            if (editorOpen) {
                if (event.key === Qt.Key_Escape) { editorOpen = false; forceActiveFocus(); event.accepted = true }
                else event.accepted = false
                return
            }
            if (event.key === Qt.Key_F11) {
                window.fullscreen = !window.fullscreen
                event.accepted = true
            } else if (event.key === Qt.Key_F9) {
                setGameOverlay(!gameOverlayOpen)
                event.accepted = true
            } else if (gameOverlayOpen) {
                if (event.key === Qt.Key_Escape) setGameOverlay(false)
                else { event.accepted = false; return }
                event.accepted = true
            } else if (event.key === Qt.Key_Escape || (event.key === Qt.Key_Backspace && panel !== "notes")) {
                if (panel !== "") { panel = ""; forceActiveFocus() }
                else if (padResizing) { finishResize(true); padResizing=false }
                else if (editing) setEditing(false)
                event.accepted = true
            } else if (panel === "") {
                if (editing && event.key === Qt.Key_Tab) {
                    shelfFocused=!shelfFocused
                    if (shelfFocused) PadFocus.move(homeShelf,0,1)
                    else forceActiveFocus()
                }
                else if (editing && event.key === Qt.Key_R) {
                    if (padResizing) { finishResize(false); padResizing=false }
                    else { startResize(selectedId); padResizing=true }
                }
                else if (editing && event.key === Qt.Key_M) padMoving=!padMoving
                else if (editing && shelfFocused && event.key === Qt.Key_Up) PadFocus.move(homeShelf,0,-1)
                else if (editing && shelfFocused && event.key === Qt.Key_Down) PadFocus.move(homeShelf,0,1)
                else if (editing && shelfFocused && event.key === Qt.Key_Left) PadFocus.move(homeShelf,-1,0)
                else if (editing && shelfFocused && event.key === Qt.Key_Right) PadFocus.move(homeShelf,1,0)
                else if (editing && shelfFocused && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) PadFocus.activate(homeShelf)
                else if (event.key === Qt.Key_Left) direction(-1,0)
                else if (event.key === Qt.Key_Right) direction(1,0)
                else if (event.key === Qt.Key_Up) direction(0,-1)
                else if (event.key === Qt.Key_Down) direction(0,1)
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                    if (editing && padResizing) { finishResize(false); padResizing=false }
                    else if (editing) { gridEditor.tab="element"; editorOpen=true }
                    else activate(selectedId)
                } else if (event.key === Qt.Key_E) setEditing(!editing)
                else return
                event.accepted = true
            }
        }

        Item {
            id: stage
            width: root.width/root.uiScale; height: root.height/root.uiScale
            anchors.centerIn: parent
            scale: root.uiScale

            Item {
                id: baseContent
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
                    focusUrl: root.displayPanel === "library" ? (libraryView.scene.bg || libraryView.scene.hero || "") : root.focusWallpaperUrl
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
                    backdrop: wallpaper.baseImage
                    homeMode: root.displayPanel === "" || root.displayPanel === "library"
                    z: -1
                }
            Rectangle {
                x: 36; y: 24; width: 42; height: 42; radius: 13; color: themeObject.colors.primary
                Glyph { name: "brand"; tint: themeObject.colors.on_primary; anchors.centerIn: parent; width: 25; height: 25; opacity: 0.9 }
            }
            Rectangle {
                x: 84; y: 19; width: 112; height: 51; radius: 12
                color: themeObject.colors.surface_container
            }
            Text {
                x: 90; y: 23; text: "ASTER"; color: themeObject.colors.on_surface
                font.pixelSize: 23; font.weight: Font.Bold; font.letterSpacing: 3
            }
            Text {
                x: 91; y: 49; text: "SHELL"; color: themeObject.colors.on_surface_variant
                font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 2
            }
            Rectangle {
                id: navigation
                visible: true
                x: parent.width*0.42-width/2; y: 12
                width: 280; height: 56; radius: 28
                color: root.displayPanel === "" ? themeObject.colors.surface_container : "transparent"
                Row {
                    anchors.centerIn: parent; spacing: 6
                    Repeater {
                        model: [
                            {id:"home", icon:"grid", label:"Inicio"},
                            {id:"library", icon:"library", label:"Biblioteca"},
                            {id:"recent", icon:"recent", label:"Recientes"},
                            {id:"notes", icon:"notes", label:"Notas"},
                            {id:"settings", icon:"settings", label:"Ajustes"}
                        ]
                        delegate: IconAction {
                            id: navItem
                            required property var modelData
                            width: 48; height: 46
                            theme: themeObject
                            icon: modelData.icon
                            label: modelData.label
                            checked: modelData.id === (root.panel === "" ? "home" : root.panel === "system" ? "settings" : root.panel)
                            onTriggered: {
                                if (root.panel === "system") {
                                    systemCenter.requestExternal(navItem.modelData.id)
                                    return
                                }
                                if (navItem.modelData.id === "home") root.panel = ""
                                else root.openAction(navItem.modelData.id,({}))
                            }
                        }
                    }
                }
            }
            Item {
                anchors.fill: parent
                opacity: ["library","system","recent"].indexOf(root.displayPanel) >= 0 ? 1-root.panelProgress : 1
                enabled: root.panel === ""
            readonly property var focusedTile: root.widget(root.selectedId)
            readonly property bool focusedGame: !root.editing && focusedTile && focusedTile.type === "game"
            Rectangle {
                x: 48; y: 91
                width: Math.min(parent.width-96,homeHeading.implicitWidth+homeSubtitle.implicitWidth+52)
                height: 49; radius: 13
                color: themeObject.colors.surface_container
            }
            Text {
                id: homeHeading
                x: 60; y: 98
                text: root.editing ? "Editar inicio" : parent.focusedGame ? "Biblioteca" : "Inicio"
                color: themeObject.colors.on_surface; font.pixelSize: themeObject.tokens.type.headline; font.weight: Font.Bold
            }
            Text {
                id: homeSubtitle
                x: homeHeading.x+homeHeading.implicitWidth+20; y: 111
                width: Math.max(0,parent.width-x-36)
                text: root.editing ? "Mueve los widgets a tu gusto" :
                    parent.focusedGame ? ((parent.focusedTile.options || {}).title || "Juego") : "Tu espacio de juego"
                elide: Text.ElideRight
                color: themeObject.colors.on_surface_variant; font.pixelSize: 17
            }
            Row {
                visible: root.editing
                anchors.right: parent.right; anchors.rightMargin: 36; y: 98; spacing: 8
                ActionChip {
                    visible: !root.infiniteHome
                    width: 174; height: 42
                    theme: themeObject; checked: true; icon: "grid"; label: "Configurar tabla"
                    onTriggered: { gridEditor.tab = "grid"; root.editorOpen = true }
                }
                ActionChip {
                    width: 100; height: 42
                    theme: themeObject; icon: "check"; label: "Listo"
                    onTriggered: root.setEditing(false)
                }
            }

            Item {
                id: board
                x: 36; y: 148; width: parent.width-72-(root.editing ? root.shelfWidth+12 : 0); height: parent.height-228
                clip: true
                MouseArea {
                    anchors.fill: parent
                    property real lastX: 0
                    property real lastY: 0
                    onPressed: function(mouse) { lastX=mouse.x; lastY=mouse.y; root.swipeX=0; root.swipeY=0 }
                    onPositionChanged: function(mouse) {
                        if (pressed) {
                            root.boardSwipe(mouse.x-lastX,mouse.y-lastY)
                            lastX=mouse.x; lastY=mouse.y
                        }
                    }
                }
                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: function(event) {
                        const d=event.angleDelta.x || event.angleDelta.y ? event.angleDelta : event.pixelDelta
                        if (!d.x && !d.y) return
                        const horizontal=(event.modifiers & Qt.ShiftModifier)!==0
                        root.boardWheel(horizontal ? -d.y/3 : -d.x/3,horizontal ? 0 : -d.y/3)
                        event.accepted=true
                    }
                }
                Item {
                    id: pageContent
                    x: root.pageShiftX; y: root.pageShiftY
                    width: board.width; height: board.height
                    opacity: root.pageReveal
                Repeater {
                    model: root.widgets
                    delegate: ElementHost {
                        id: tile
                        required property var modelData
                        element: modelData
                        meta: root.meta(modelData.type)
                        services: servicesData
                        theme: themeObject
                        renderScale: root.uiScale
                        reduceMotion: store.reduceMotion
                        glassMode: wallpaper.baseReady || wallpaper.focusAmount > 0
                        selected: root.selectedId === element.id
                        editing: root.editing
                        inViewport: !root.infiniteHome || root.dragId === element.id ||
                            (root.resizing && root.selectedId === element.id) ||
                            (element.x+element.w >= root.homePanX-2 && element.y+element.h >= root.homePanY-2 &&
                             element.x <= root.homePanX+root.viewColumns+2 && element.y <= root.homePanY+root.viewRows+2)
                        visible: inViewport
                        x: (element.x-root.homePanX)*(root.cellW+root.gap)
                        y: (element.y-root.homePanY)*(root.cellH+root.gap)
                        width: element.w*root.cellW+(element.w-1)*root.gap
                        height: element.h*root.cellH+(element.h-1)*root.gap
                        Behavior on x { enabled: root.editing && !root.infiniteHome && !store.reduceMotion; NumberAnimation { duration: themeObject.tokens.motion.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: themeObject.tokens.motion.spatial } }
                        Behavior on y { enabled: root.editing && !root.infiniteHome && !store.reduceMotion; NumberAnimation { duration: themeObject.tokens.motion.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: themeObject.tokens.motion.spatial } }
                        onSelectedRequested: function(id) { root.selectedId = id }
                        onActivated: function(action,payload) {
                            root.selectedId = tile.element.id
                            root.openAction(action,payload)
                        }
                        onDragBegan: function(id,x,y,ox,oy) { root.beginDrag(id,x,y,ox,oy) }
                        onDragMoved: function(x,y) { root.updateDrag(x,y) }
                        onDragEnded: function(cancelled) { root.endDrag(cancelled) }
                        onSettingsRequested: function(id) {
                            root.selectedId=id; gridEditor.tab="element"; root.editorOpen=true
                        }
                        onResizeBegan: function(id) { root.startResize(id) }
                        onResizeMoved: function(x,y) { root.updateResize(x,y) }
                        onResizeEnded: function(cancelled) { root.finishResize(cancelled) }
                        onSwiped: function(dx,dy) { root.boardSwipe(dx,dy) }
                        onSwipeStarted: { root.swipeX=0; root.swipeY=0 }
                    }
                }
                Rectangle {
                    visible: (root.dragId !== "" && root.previewValid) || root.resizing
                    property var dragged: root.widget(root.dragId)
                    property var sizing: root.resizing ? root.widget(root.selectedId) : null
                    x: ((sizing ? sizing.x : root.previewX)-root.homePanX)*(root.cellW+root.gap)
                    y: ((sizing ? sizing.y : root.previewY)-root.homePanY)*(root.cellH+root.gap)
                    width: sizing ? root.resizeW*root.cellW+(root.resizeW-1)*root.gap : dragged ? dragged.w*root.cellW+(dragged.w-1)*root.gap : 0
                    height: sizing ? root.resizeH*root.cellH+(root.resizeH-1)*root.gap : dragged ? dragged.h*root.cellH+(dragged.h-1)*root.gap : 0
                    radius: 24; color: Qt.alpha(themeObject.colors.primary,0.15); border.color: themeObject.colors.primary; border.width: 3
                    z: 5
                    Behavior on x { enabled: !store.reduceMotion; NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: !store.reduceMotion; NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                    Behavior on width { enabled: !store.reduceMotion; NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                    Behavior on height { enabled: !store.reduceMotion; NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                }
                }
            }
            HomeShelf {
                id: homeShelf
                visible: root.editing
                x: board.x+board.width+12; y: board.y
                width: root.shelfWidth; height: board.height
                theme: themeObject
                catalog: servicesData.catalog
                games: dconsole.catalog
                mode: root.homeState.mode
                padFocused: root.shelfFocused
                onAddWidget: function(type) { root.addHomeItem(type,null) }
                onAddGame: function(game) {
                    root.addHomeItem("game",{gameId:game.id,title:game.title,
                        iconUrl:LibraryModel.asset(game.coverUrl || game.cover_url || game.cover_path || game.iconUrl || game.icon_url),
                        bannerUrl:LibraryModel.asset(game.bannerUrl || game.banner_url || game.hero_path || game.bgUrl)})
                }
                onAddGames: function(games) {
                    let added=0
                    for (const game of games) {
                        if (root.addHomeItem("game",{gameId:game.id,title:game.title,
                            iconUrl:LibraryModel.asset(game.coverUrl || game.cover_url || game.cover_path || game.iconUrl || game.icon_url),
                            bannerUrl:LibraryModel.asset(game.bannerUrl || game.banner_url || game.hero_path || game.bgUrl)})) {
                            homeShelf.removeSelection(game.id)
                            added++
                        } else break
                    }
                    if (added) root.notify(added+" juegos añadidos al inicio.")
                }
                onModeRequested: function(mode) { root.setHomeMode(mode) }
                onPageRequested: function(dx,dy) { root.goHomePage(dx,dy) }
                onMoveRequested: function(dx,dy) {
                    if (root.saveHome(Home.transfer(root.homeState,root.selectedId,dx,dy))) {
                        root.selectedId=root.widgets[root.widgets.length-1].id
                        root.revealSelected()
                    }
                    else root.notify("La página de destino no tiene espacio.")
                }
                onSettingsRequested: { gridEditor.tab="element"; root.editorOpen=true }
            }
            Rectangle { x: 36; y: parent.height-70; width: parent.width-72; height: 1; color: themeObject.colors.outline_variant }
            Rectangle {
                visible: !root.editing
                x: 28; y: parent.height-62; width: homeHints.implicitWidth+16; height: 38; radius: 12
                color: themeObject.colors.surface_container
            }
            Row {
                id: homeHints
                x: 36; y: parent.height-56; spacing: 20
                visible: !root.editing
                Text { text: "← ↑ ↓ → / Cruceta"; color: themeObject.colors.primary; font.pixelSize: 17; font.weight: Font.DemiBold }
                Text { text: root.editing ? "Mover" : "Navegar"; color: themeObject.colors.on_surface_variant; font.pixelSize: 16 }
                Text { text: "Enter / A"; color: themeObject.colors.primary; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { text: root.editing ? "Guardar y salir" : "Abrir"; color: themeObject.colors.on_surface_variant; font.pixelSize: 16 }
                Item {
                    width: 110; height: 26
                    Row {
                        anchors.verticalCenter: parent.verticalCenter; spacing: 8
                        Text { text: "E / X"; color: themeObject.colors.primary; font.pixelSize: 16; font.weight: Font.DemiBold }
                        Text { text: root.editing ? "Listo" : "Editar"; color: themeObject.colors.on_surface_variant; font.pixelSize: 16 }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.setEditing(!root.editing)
                    }
                }
            }
            Row {
                x: 36; y: parent.height-56; spacing: 16
                visible: root.editing
                Repeater {
                    model: [root.padMoving ? "Mover activo" : "Cruceta · Seleccionar","Start / M · Mover","Y / R · Tamaño","A · Ajustes","X / Tab · Panel"]
                    delegate: Text {
                        required property string modelData
                        text: modelData
                        color: themeObject.colors.on_surface_variant
                        font.pixelSize: 14
                    }
                }
            }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 36; y: parent.height-67; spacing: 4
                visible: !root.editing && (root.infiniteHome || root.homeState.pages.length>1)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.infiniteHome ? "Lienzo infinito" : "Página "+(root.homeState.pageX+1)+", "+(root.homeState.pageY+1)
                    color: themeObject.colors.on_surface_variant; font.pixelSize: 13
                }
                Repeater {
                    model: [{t:"←",x:-1,y:0},{t:"→",x:1,y:0},{t:"↑",x:0,y:-1},{t:"↓",x:0,y:1}]
                    delegate: Item {
                        required property var modelData
                        width: 38; height: 36
                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData.t
                            color: themeObject.colors.on_surface
                            font.pixelSize: 22
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.goHomePage(parent.modelData.x,parent.modelData.y)
                        }
                    }
                }
            }
            }

            }

            HomeIsland {
                anchors.fill: parent
                z: 10
                visible: framePrefs.values.islandWidget === "media" &&
                    ((root.displayPanel === "" && !root.editing) || root.displayPanel === "status" || root.displayPanel === "media")
                opacity: root.displayPanel === "status" ? 1-root.panelProgress : 1
                theme: themeObject
                settings: framePrefs.values
                services: servicesData
                onPlayerRequested: { root.panel = "media"; mediaPopup.forceActiveFocus() }
            }
            StatusIsland {
                anchors.fill: parent
                z: 11
                theme: themeObject
                settings: framePrefs.values
                progress: root.displayPanel === "status" ? root.panelProgress : 0
                backdrop: baseContent
            }
            Item {
                anchors.fill: parent
                z: 11
                visible: root.displayPanel === "status"
                Rectangle {
                    anchors.fill: parent
                    color: Qt.alpha(themeObject.colors.scrim, 0.05 * root.panelProgress)
                    MouseArea { anchors.fill: parent; onClicked: { root.panel = ""; root.forceActiveFocus() } }
                }
                QuickShade {
                    id: quickShade
                    anchors.fill: parent
                    theme: themeObject
                    progress: root.panelProgress
                    tabWidth: framePrefs.values.tabWidth
                    panelWidth: framePrefs.values.panelWidth
                    page: root.statusPage
                    onPageRequested: function(page) { root.statusPage = page }
                    timeText: root.timeText
                    batteryText: root.batteryText
                    hasBattery: root.hasBattery
                    batteryLevel: root.batteryLevel
                    volume: root.volume
                    muted: root.muted
                    audioAvailable: root.audioAvailable
                    notifications: root.notificationService ? root.notificationService.entries : []
                    notificationsAvailable: !!root.notificationService
                    onDismissRequested: function(index) {
                        if (root.notificationService) root.notificationService.dismiss(root.notificationService.entries[index])
                    }
                    onCloseRequested: { root.panel = ""; root.forceActiveFocus() }
                    onEditRequested: root.setEditing(true)
                    onNotesRequested: root.panel = "notes"
                    onBatteryRequested: root.statusPage = "battery"
                    onThemeRequested: root.openSystem("appearance")
                    onAudioRequested: root.openSystem("audio")
                    onVolumeRequested: function(value) { root.setVolume(value) }
                    onMuteRequested: if (root.audioAvailable) root.audioSink.audio.muted = !root.muted
                }
            }
            StatusHeader {
                z: 12
                anchors.right: parent.right; anchors.rightMargin: 16+framePrefs.values.notchRadius
                y: 14; width: framePrefs.values.tabWidth-2*framePrefs.values.notchRadius-8; height: 56
                theme: themeObject
                timeText: root.timeText
                dateText: root.dateText
                hasBattery: root.hasBattery
                batteryLevel: root.batteryLevel
                batteryState: servicesData.batteryState
                notificationCount: root.notificationService ? root.notificationService.entries.length : 0
                expanded: root.displayPanel === "status"
                standalone: root.displayPanel === ""
                onRequested: function(page) {
                    if (root.displayPanel === "status") root.statusPage = page
                    else root.openStatus(page)
                }
            }
            LockPreview {
                anchors.fill: parent
                z: 40
                visible: root.lockPreviewOpen
                enabled: visible
                theme: themeObject
                reduceMotion: store.reduceMotion
                motionMs: framePrefs.values.motionMs
                services: servicesData
                wallpaper: store.backgroundUrl
                liveNotifications: !!root.notificationService
                notifications: root.notificationService ? root.notificationService.entries : []
                unlockMode: store.unlockMode
                onDismissRequested: function(index) {
                    if (root.notificationService) root.notificationService.dismiss(root.notificationService.entries[index])
                    else {
                        const next = lockPreview.demoEntries.slice()
                        next.splice(index,1)
                        lockPreview.demoEntries = next
                    }
                }
                id: lockPreview
                onCloseRequested: { root.lockPreviewOpen = false; root.forceActiveFocus() }
            }
            FrameEditor {
                id: frameEditor
                anchors.fill: parent
                z: 21
                visible: root.frameEditorOpen
                theme: themeObject
                preferences: framePrefs
                onCloseRequested: { root.frameEditorOpen = false; root.forceActiveFocus() }
            }
            GridEditor {
                id: gridEditor
                anchors.fill: parent
                z: 20
                visible: root.editorOpen
                theme: themeObject
                layout: root.layoutState
                catalog: servicesData.catalog
                selectedId: root.selectedId
                onCloseRequested: { root.editorOpen = false; root.forceActiveFocus() }
                onGridRequested: function(columns,rows) { root.editorResult(Grid.resizeGrid(root.layoutState,columns,rows)) }
                onSizeRequested: function(width,height) { root.resizeSelected(width,height) }
                onAddRequested: function(type) {
                    if (root.addHomeItem(type,null)) gridEditor.tab = "element"
                }
                onRemoveRequested: {
                    if (root.widget(root.selectedId)) root.editorResult(Grid.remove(root.layoutState,root.selectedId))
                }
                onSelectRequested: function(id) { root.selectedId = id }
                onOptionsRequested: function(options,style) {
                    root.editorResult(Grid.update(root.layoutState,root.selectedId,options,style))
                }
            }
            DetailFrame {
                id: detailFrame
                anchors.fill: parent
                z: 10
                theme: themeObject
                kind: ["status", "library", "recent", "system", "media"].indexOf(root.displayPanel) >= 0 ? "" : root.displayPanel
                progress: root.panelProgress
                originX: root.panelOriginX
                originY: root.panelOriginY
                timeText: root.timeText
                dateText: root.dateText
                batteryText: root.batteryText
                notesText: store.notesText
                seed: store.themeSeed
                onCloseRequested: { root.panel = ""; root.forceActiveFocus() }
                onEditRequested: root.setEditing(true)
                onLockPreviewRequested: { root.panel = ""; root.lockPreviewOpen = true }
                unlockMode: store.unlockMode
                onUnlockModeRequested: function(mode) { store.unlockMode = mode }
                onFrameRequested: { root.panel = ""; root.frameEditorOpen = true }
                onLibrarySettingsRequested: root.openLibrarySettings()
                onResetRequested: root.resetLayout()
                onFullscreenRequested: { window.fullscreen = !window.fullscreen; root.panel = ""; root.forceActiveFocus() }
                onThemeRequested: function(seed,mode) { root.setTheme(seed,mode) }
                onModeRequested: function(mode) { root.setMode(mode) }
                onBackgroundRequested: wallpaperPicker.open()
                onWallpaperColorsRequested: { store.useWallpaperColors = true; root.applyPalette(themeObject.mode) }
                onBackgroundClearRequested: { store.backgroundUrl = ""; store.useWallpaperColors = false; root.applyPalette(themeObject.mode) }
                hasBackground: store.backgroundUrl !== ""
                appearance: themeObject.appearance
                onNotesEdited: function(value) { store.notesText = value }
            }
            LibraryView {
                id: libraryView
                onPinRequested: function(game) {
                    const ok=root.addHomeItem("game",{gameId:game.id,title:game.title,
                        iconUrl:LibraryModel.asset(game.cover_path || game.iconUrl || game.icon_url),
                        bannerUrl:LibraryModel.asset(game.hero_path || game.bannerUrl || game.banner_url)})
                    libraryView.showToast(ok ? "Añadido al inicio" : "No hay espacio en el inicio.")
                }
                anchors.fill: parent
                z: 12
                theme: themeObject
                renderScale: root.uiScale
                frameSettings: framePrefs.values
                backend: dconsole
                assetsJson: store.libraryAssetsJson
                defaultsJson: store.libraryDefaultsJson
                reduceMotion: store.reduceMotion
                motionMs: framePrefs.values.motionMs
                onAssetsEdited: function(json) { store.libraryAssetsJson=json }
                visible: root.displayPanel === "library" && root.panelProgress > 0
                opacity: root.panelProgress
                scale: Motion.screenScale(root.panelProgress,store.reduceMotion)
                onCloseRequested: { root.panel = ""; root.forceActiveFocus() }
                onManageRequested: function(mode) { root.openLibraryManager(mode) }
            }
            MediaPopup {
                id: mediaPopup
                anchors.fill: parent
                z: 16
                theme: themeObject
                services: servicesData
                rightInset: 24
                progress: root.displayPanel === "media" ? root.panelProgress : 0
                visible: root.displayPanel === "media" && root.panelProgress > 0
                onCloseRequested: { root.panel = ""; root.forceActiveFocus() }
                onAudioSettingsRequested: root.openSystem("audio")
            }
            SystemCenter {
                id: systemCenter
                x: 36; y: 88; width: parent.width-72; height: parent.height-112
                z: 14
                theme: themeObject
                backend: dconsole
                systemData: servicesData
                preferences: store
                framePreferences: framePrefs
                effectiveScale: Viewport.effectivePercent(root.width,root.height,store.uiScalePercent)
                fullscreen: window.fullscreen
                visible: root.displayPanel === "system" && root.panelProgress > 0
                opacity: root.panelProgress
                scale: Motion.screenScale(root.panelProgress,store.reduceMotion)
                onCloseRequested: { root.panel=""; root.forceActiveFocus() }
                onExternalRequested: function(destination) {
                    if (destination === "home") { root.panel=""; root.forceActiveFocus() }
                    else root.openAction(destination,({}))
                }
                onCommandRequested: function(command,value) { root.systemCommand(command,value) }
            }
            LibraryManager {
                id: libraryManager
                anchors.fill: parent
                z: 30
                theme: themeObject
                backend: dconsole
                reduceMotion: store.reduceMotion
                motionMs: framePrefs.values.motionMs
                visible: root.libraryManagerOpen
                onCloseRequested: { root.libraryManagerOpen = false; libraryView.forceActiveFocus() }
            }
            AssetEditor {
                id: librarySettings
                anchors.fill: parent
                z: 40
                theme: themeObject
                globalMode: true
                reduceMotion: store.reduceMotion
                motionMs: framePrefs.values.motionMs
                onSaved: function(settings) {
                    store.libraryDefaultsJson=JSON.stringify(settings)
                    if (clearOverrides) store.libraryAssetsJson="{}"
                    else if (applyDisplayToAll)
                        store.libraryAssetsJson=JSON.stringify(LibraryModel.withoutDisplayOverrides(LibraryModel.readAssets(store.libraryAssetsJson)))
                    root.closeLibrarySettings()
                }
                onCancelled: root.closeLibrarySettings()
            }
            SessionHistory {
                id: historyView
                anchors.fill: parent
                anchors.margins: 24
                anchors.topMargin: 86
                z: 12
                theme: themeObject
                backend: dconsole
                visible: root.displayPanel === "recent" && root.panelProgress > 0
                opacity: root.panelProgress
                scale: Motion.screenScale(root.panelProgress,store.reduceMotion)
                onCloseRequested: { root.panel = ""; root.forceActiveFocus() }
            }
            SessionOverlay {
                id: overlayPreview
                anchors.fill: parent
                z: 30
                theme: themeObject
                backend: dconsole
                systemData: servicesData
                reduceMotion: store.reduceMotion
                motionMs: framePrefs.values.motionMs
                visible: root.gameOverlayOpen && !window.gameLayer
                onCloseRequested: root.setGameOverlay(false)
                onCaptureRequested: root.captureFromOverlay()
            }
            Rectangle {
                z: 60
                visible: root.notice !== ""
                anchors.horizontalCenter: parent.horizontalCenter
                y: 82; width: noticeText.implicitWidth+36; height: 44; radius: 22
                color: themeObject.colors.surface_container_high
                Text {
                    id: noticeText
                    anchors.centerIn: parent; text: root.notice
                    color: themeObject.colors.on_surface; font.pixelSize: 16
                }
            }
        }
    }
}

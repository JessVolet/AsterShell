pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import QtQuick.Shapes
import "LibraryModel.js" as Model
import "LibraryCanvas.js" as Renderer
import "../system/NavigationMotion.js" as Motion
import "../motion/FrameGeometry.js" as Frame

// One canvas owns the entire library presentation and its frame-local hit regions.
Item {
    id: view
    required property var theme
    required property var backend
    property bool reduceMotion: false
    property int motionMs: 250
    property real renderScale: 1
    required property var frameSettings
    readonly property bool detailOpen: !!selected
    onDetailOpenChanged: detailMotion.restart()
    property string assetsJson: "{}"
    property string defaultsJson: "{}"
    signal assetsEdited(string json)
    readonly property var assetOverrides: Model.readAssets(assetsJson)
    readonly property var assetDefaults: Model.readAssets(defaultsJson)
    readonly property bool assetEditorOpen: assetEditor.visible
    signal closeRequested()
    signal manageRequested(string mode)
    signal pinRequested(var game)
    property var selected: null
    property int folderIndex: 0
    property int gameIndex: 0
    property real folderOffset: 0
    property real carouselOffset: 0
    property int focusZone: 0 // Grid, platforms, or actions
    property int actionIndex: 0
    readonly property bool railFocused: focusZone===1
    property int tab: 0
    property real scroll: 0
    property var detail: null
    property var achievementData: null
    property string achievementError: ""
    property string detailRequest: ""
    property string achievementRequest: ""
    property string favoriteRequest: ""
    property var favoriteGameId: null
    property string toast: ""
    property var hits: []
    property var hover: null
    property var imageStates: ({})
    property var imageDimensions: ({})
    property bool animateCarousel: true
    readonly property real dpr: Math.max(1, Screen.devicePixelRatio)
    readonly property real rasterScale: Math.max(1, dpr*renderScale)
    readonly property var folders: Model.folders(backend.catalog || [])
    readonly property var games: folders[folderIndex] ? folders[folderIndex].games : []
    readonly property var game: games[gameIndex] || null
    readonly property var current: selected ? Object.assign({}, detail && detail.game ? detail.game : {}, selected) : game
    readonly property var awards: Model.achievements(achievementData || (detail && detail.cached_achievements))
    readonly property var ink: ({
        surface:String(theme.colors.surface), container:String(theme.colors.surface_container_high),
        text:String(theme.colors.on_surface), muted:String(theme.colors.on_surface_variant),
        accent:String(theme.colors.primary), onAccent:String(theme.colors.on_primary),
        primaryContainer:String(theme.colors.primary_container),
        onPrimaryContainer:String(theme.colors.on_primary_container)
    })
    function settingsFor(g) { return Model.assetSettings(assetOverrides,g,assetDefaults) }
    function inheritedFor(g) { return Model.assetSettings({},g,assetDefaults) }
    function iconFor(g) { return g ? Model.asset(settingsFor(g).icon || g.iconUrl || g.icon_url || g.cover_path) : "" }
    function coverFor(g) {
        return g ? Model.asset(settingsFor(g).icon || g.coverUrl || g.cover_url || g.cover_path || g.iconUrl || g.icon_url) : ""
    }
    readonly property var gridLayout: {
        const b=Renderer.bounds(width,height)
        return Renderer.layout(b.w,b.h)
    }
    function heroFor(g) { return g ? Model.asset(settingsFor(g).banner || g.bannerUrl || g.banner_url || g.hero_path || g.bgUrl) : "" }
    function editAssets() {
        const target=selected || game
        if (!target || target.id === undefined) return
        assetEditor.targetId=String(target.id)
        assetEditor.original={icon:Model.asset(target.iconUrl || target.icon_url || target.cover_path),
            banner:Model.asset(target.bannerUrl || target.banner_url || target.hero_path || target.bgUrl),
            bg:Model.asset(target.bgUrl || target.bg_url)}
        assetEditor.open(settingsFor(target),inheritedFor(target))
    }
    function assetGamepadPress(code) { assetEditor.gamepadPress(code) }
    readonly property var scene: ({
        toast:toast, hover:hover, selected:selected ? current : null, folders:folders, folderIndex:folderIndex, games:games,
        game:game, gameIndex:gameIndex, offset:carouselOffset, folderOffset:folderOffset, railFocused:railFocused, focusZone:focusZone, actionIndex:actionIndex, tab:tab, scroll:scroll,
        hero:heroFor(current), icon:iconFor(current), iconFor:iconFor, coverFor:coverFor,
        bg:current ? Model.asset(settingsFor(current).bg || current.bgUrl || current.bg_url) : "",
        bannerFit:settingsFor(current).bannerFit, bgFit:settingsFor(current).bgFit,
        iconSize:settingsFor(current).iconSize,
        iconFit:settingsFor(current).iconFit,
        iconFitFor:function(g) { return settingsFor(g).iconFit },
        rowsFor:function(items,offset,w,h) { return Model.rows(items,offset,w,h,settingsFor) },
        canSync:backend.connected && !backend.catalogRequest,
        color:current && /^#[0-9a-fA-F]{6}$/.test(current.themeColor || current.theme_color || "")
            ? (current.themeColor || current.theme_color) : ink.accent,
        time:Model.time(current && current.playtime_sec), date:Model.date(current && current.last_played_at),
        summary:current ? (current.summary || current.synopsis || current.description || "") : "",
        achievements:awards,
        achievementLabel:achievementData || (detail && detail.cached_achievements)
            ? "Logros " + ((achievementData || detail.cached_achievements).NumAwardedToUser || 0) + "/" + ((achievementData || detail.cached_achievements).NumAchievements || awards.length) : "Logros —",
        achievementMessage:achievementError || (selected && (selected.ra_game_id || (detail && detail.ra_match)) ? "Sin logros disponibles." : "Sin asociación con RetroAchievements."),
        empty:!backend.connected ? "Conecta Dconsole para ver tu biblioteca." :
            backend.catalogError || (backend.catalogRequest ? "Cargando biblioteca…" : "No hay juegos en esta carpeta.")
    })
    Behavior on carouselOffset {
        enabled: view.animateCarousel && !view.reduceMotion
        NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
    }
    Behavior on folderOffset {
        enabled: !view.reduceMotion
        NumberAnimation { duration: view.theme.tokens.motion.normal; easing.type: Easing.OutCubic }
    }
    function selectFolder(i) {
        const n=Model.clamp(i,0,folders.length-1)
        if (n === folderIndex) return
        folderIndex=n; folderOffset=n
        animateCarousel=false
        gameIndex=0; carouselOffset=0
        animateCarousel=true
    }
    function selectGame(i) {
        if (!games.length) return
        gameIndex=Model.clamp(i,0,games.length-1)
        carouselOffset=Math.floor(gameIndex/gridLayout.columns)
    }
    onGridLayoutChanged: {
        carouselOffset=Math.floor(gameIndex/gridLayout.columns)
    }
    function openDetail() {
        if (!game) return
        focusZone=0
        selected=game; tab=0; scroll=0; detail=null; achievementData=null; achievementError=""
        detailRequest=backend.request("library.detail",{game_id:game.id})
        achievementRequest=game.ra_game_id ? backend.request("ra.game_achievements",{game_id:game.ra_game_id}) : ""
    }
    function back() {
        if (selected) { selected=null; detail=null; detailRequest=""; achievementRequest=""; scroll=0 }
        else closeRequested()
    }
    function launch() {
        if (!current) return
        const error=backend.launchGame(current)
        showToast(error || "Lanzamiento solicitado")
    }
    function favorite() {
        if (selected && backend.connected) {
            favoriteGameId=selected.id
            favoriteRequest=backend.request("library.favorite", {game_id:selected.id, favorite:!(selected.is_favorite || selected.favorite)})
        }
    }
    function showToast(message) { toast=message; toastTimer.restart() }
    function changeTab(i) { tab=Model.clamp(i,0,2); scroll=0 }
    function scrollBy(amount) {
        if (selected && tab===1) {
            const available=Math.max(40,height-Math.min(height*0.34,310)-130)
            scroll=Model.clamp(scroll+amount,0,Math.max(0,awards.length*54-available))
        } else if (!selected) selectGame(gameIndex+(amount>0 ? gridLayout.columns : -gridLayout.columns))
    }
    function gamepadMove(dx,dy) {
        if (selected) {
            if (dx) changeTab(tab+dx)
            if (dy) scrollBy(dy*54)
        } else if (focusZone===2) {
            const first=games.length ? 0 : 3
            if (dx) actionIndex=Model.clamp(actionIndex+dx,first,5)
            if (dy>0) focusZone=1
        } else if (railFocused) {
            if (dx) selectFolder(folderIndex+dx)
            if (dy>0) focusZone=0
            if (dy<0) { focusZone=2; actionIndex=games.length ? 0 : 3 }
        } else {
            const columns=gridLayout.columns
            const col=gameIndex%columns
            if ((dy<0 && gameIndex<columns) || !games.length) focusZone=1
            else if (dy) selectGame(gameIndex+dy*columns)
            if (dx && col+dx>=0 && col+dx<columns && gameIndex+dx<games.length)
                selectGame(gameIndex+dx)
        }
    }
    function overPlatformRail(y) {
        const b=Renderer.bounds(width,height)
        const l=Renderer.layout(b.w,b.h)
        return y>=b.y+l.railTop && y<=b.y+l.railTop+l.railHeight
    }
    function gamepadAccept() {
        if (selected) launch()
        else if (focusZone===2) action({action:["detail","play","pin","add","scrape","settings"][actionIndex]})
        else if (railFocused) focusZone=0
        else openDetail()
    }
    function action(h) {
        if (!h) return
        hover=null
        switch(h.action) {
        case "folder": focusZone=1; selectFolder(h.value); break
        case "game": {
            const already=gameIndex===h.value && !railFocused
            focusZone=0
            if (already) openDetail()
            else selectGame(h.value)
            break
        }
        case "detail": openDetail(); break
        case "play": launch(); break
        case "pin": if (current) pinRequested(current); break
        case "favorite": favorite(); break
        case "tab": changeTab(h.value); break
        case "back": back(); break
        case "sync": backend.request("library.sync"); break
        case "add": manageRequested("add"); break
        case "scrape": manageRequested("scrape"); break
        case "editAssets": editAssets(); break
        case "settings": manageRequested("settings"); break
        }
    }
    function imageReady(url) {
        if (!url) return null
        if (!imageStates[url]) {
            imageStates[url]=true
            canvas.loadImage(url)
            Qt.callLater(function() { probeImage.createObject(view,{probeUrl:url}) })
        }
        return canvas.isImageLoaded(url) ? imageDimensions[url] || null : null
    }
    // Canvas does not expose intrinsic image dimensions. These invisible
    // probes provide them before any artwork is drawn.
    Component {
        id: probeImage
        Image {
            id: probe
            property string probeUrl
            visible: false
            asynchronous: true
            cache: false
            source: probeUrl
            onStatusChanged: {
                if (status === Image.Ready && implicitWidth > 0 && implicitHeight > 0) {
                    view.imageDimensions[String(probeUrl)]={w:implicitWidth,h:implicitHeight}
                    canvas.requestPaint()
                    Qt.callLater(function() { probe.destroy() })
                } else if (status === Image.Error) Qt.callLater(function() { probe.destroy() })
            }
        }
    }
    onVisibleChanged: {
        if (visible) { backend.refreshCatalog(); forceActiveFocus(); canvas.requestPaint() }
        else assetEditor.visible=false
    }
    onFoldersChanged: {
        if (!folders || !games || !gridLayout) return
        folderIndex=Model.clamp(folderIndex,0,folders.length-1)
        folderOffset=folderIndex
        if (gameIndex>=games.length) {
            gameIndex=Math.max(0,games.length-1)
            carouselOffset=Math.floor(gameIndex/gridLayout.columns)
        }
    }
    onSceneChanged: canvas.requestPaint()
    onInkChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    onRasterScaleChanged: canvas.requestPaint()
    Keys.onPressed: function(e) {
        if (e.key===Qt.Key_Left) gamepadMove(-1,0)
        else if (e.key===Qt.Key_Right) gamepadMove(1,0)
        else if (e.key===Qt.Key_Up) gamepadMove(0,-1)
        else if (e.key===Qt.Key_Down) gamepadMove(0,1)
        else if (e.key===Qt.Key_Return || e.key===Qt.Key_Enter || e.key===Qt.Key_Space) gamepadAccept()
        else if (e.key===Qt.Key_Escape || e.key===Qt.Key_Backspace) back()
        else if (e.key===Qt.Key_F && selected) favorite()
        else if (e.key===Qt.Key_P && current) launch()
        else if (e.key===Qt.Key_E && current) editAssets()
        else if (!selected && e.key===Qt.Key_M) manageRequested("add")
        else if (!selected && e.key===Qt.Key_S) manageRequested("scrape")
        else if (e.key===Qt.Key_Comma) manageRequested("settings")
        else { e.accepted=false; return }
        e.accepted=true
    }
    Connections {
        target: view.backend
        function onConnectedChanged() { if (view.visible && view.backend.connected) view.backend.refreshCatalog() }
        function onEventReceived(topic, payload) {
            if (view.visible && (topic==="library.synced" || topic.startsWith("session."))) view.backend.refreshCatalog()
        }
        function onResponseReceived(id, action, data, error) {
            if (id===view.detailRequest && !error) {
                view.detail=data
                if (!view.achievementRequest && data && data.ra_match && data.ra_match.ra_game_id)
                    view.achievementRequest=view.backend.request("ra.game_achievements",{game_id:data.ra_match.ra_game_id})
            }
            if (id===view.achievementRequest) {
                view.achievementData=error ? null : data
                view.achievementError=error || ""
            }
            if (id===view.favoriteRequest) {
                if (error) view.showToast(error)
                else {
                    if (view.selected && view.selected.id===view.favoriteGameId) {
                        const g=Object.assign({},view.selected)
                        g.is_favorite=!(g.is_favorite || g.favorite)
                        if (g.favorite !== undefined) g.favorite=g.is_favorite
                        view.selected=g
                        view.showToast(g.is_favorite ? "Añadido a favoritos" : "Eliminado de favoritos")
                    }
                    view.backend.refreshCatalog()
                }
            }
            if (action==="library.sync") {
                view.showToast(error || "Biblioteca sincronizada")
                if (!error) view.backend.refreshCatalog()
            }
            if (action==="library.launch" && error) view.showToast(error)
        }
    }
    Shape {
        anchors.fill: parent
        ShapePath {
            strokeColor: "transparent"
            fillColor: Qt.alpha(view.theme.colors.surface,0.96)
            PathSvg { path: Frame.contentFramePath(Frame.geometry(view.width,view.height,view.frameSettings,0)) }
        }
    }
    Canvas {
        id: canvas
        width: Math.ceil(view.width*view.rasterScale)
        height: Math.ceil(view.height*view.rasterScale)
        scale: 1/view.rasterScale
        transformOrigin: Item.TopLeft
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate
        onImageLoaded: requestPaint()
        onPaint: {
            if (view.width<=0 || view.height<=0) return
            const c=getContext("2d")
            c.reset()
            c.scale(view.rasterScale,view.rasterScale)
            view.hits=Renderer.draw(c,view.width,view.height,view.scene,view.ink,view.imageReady)
        }
    }
    Rectangle {
        id: heading
        readonly property var bounds: Renderer.bounds(view.width,view.height)
        visible: !view.selected
        x: bounds.x; y: bounds.y
        width: Math.min(bounds.w,headingTitle.implicitWidth + (view.game ? Math.min(420,gameHeading.implicitWidth)+14 : 0) + 24)
        height: 44
        radius: 12
        color: view.theme.colors.surface
        Row {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 14
            Text {
                id: headingTitle
                anchors.verticalCenter: parent.verticalCenter
                text: "Biblioteca"
                color: view.theme.colors.on_surface
                font.pixelSize: 26; font.weight: Font.Bold
            }
            Text {
                id: gameHeading
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0,heading.width-headingTitle.width-40)
                text: view.game ? view.game.title : ""
                elide: Text.ElideRight
                color: view.theme.colors.on_surface_variant
                font.pixelSize: 18; font.weight: Font.Medium
            }
        }
    }
    NumberAnimation {
        id: detailMotion
        target: canvas; property: "opacity"
        from: view.reduceMotion ? 1 : 0.55; to: 1
        duration: Motion.duration("fade",view.motionMs,view.reduceMotion)
        easing.type: Easing.OutCubic
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        cursorShape: view.hover ? Qt.PointingHandCursor : Qt.ArrowCursor
        preventStealing: true
        property real downX: 0
        property real downY: 0
        onPressed: function(mouse) { downX=mouse.x; downY=mouse.y; view.forceActiveFocus() }
        onPositionChanged: function(mouse) {
            const h=Model.hit(view.hits,mouse.x,mouse.y)
            if ((!h && view.hover) || (h && (!view.hover || h.action!==view.hover.action || h.value!==view.hover.value)))
                view.hover=h
        }
        onExited: view.hover=null
        onReleased: function(mouse) {
            const dx=mouse.x-downX, dy=mouse.y-downY
            if (Math.max(Math.abs(dx),Math.abs(dy))>35) {
                if (Math.abs(dx)>Math.abs(dy)) view.gamepadMove(dx<0 ? 1 : -1,0)
                else if (view.selected) view.scrollBy(-dy)
                else view.gamepadMove(0,dy<0 ? 1 : -1)
            } else view.action(Model.hit(view.hits,mouse.x,mouse.y))
        }
        onWheel: function(wheel) {
            const d=wheel.angleDelta.y || wheel.pixelDelta.y
            if (d) {
                if (!view.selected && view.overPlatformRail(wheel.y))
                    view.selectFolder(view.folderIndex+(d<0 ? 1 : -1))
                else view.scrollBy(d<0 ? (view.selected ? 54 : 1) : (view.selected ? -54 : -1))
            }
        }
    }
    Timer { id: toastTimer; interval: 2600; onTriggered: view.toast="" }
    AssetEditor {
        id: assetEditor
        anchors.fill: parent
        z: 5
        theme: view.theme
        reduceMotion: view.reduceMotion
        motionMs: view.motionMs
        property string targetId: ""
        onSaved: function(settings) {
            const next=Object.assign({},view.assetOverrides)
            const inherited=Model.assetSettings({},{id:targetId},view.assetDefaults)
            const diff=Model.assetDifference(settings,inherited)
            if (Object.keys(diff).length) next[targetId]=diff
            else delete next[targetId]
            view.assetsEdited(JSON.stringify(next))
            view.showToast("Arte guardado")
            view.forceActiveFocus()
        }
        onCancelled: view.forceActiveFocus()
    }
}

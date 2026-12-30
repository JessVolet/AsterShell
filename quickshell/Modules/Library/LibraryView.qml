pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import "LibraryModel.js" as Model
import "LibraryCanvas.js" as Renderer
import "../../Services/NavigationMotion.js" as Motion
import "../../Motion" as Physics
import "../../Widgets" as Widgets

// One canvas owns the entire library presentation and its frame-local hit regions.
Item {
    id: view
    required property var theme
    required property var backend
    property bool reduceMotion: false
    property int motionMs: 250
    property real renderScale: 1
    property int previousFolder: 0
    onFolderIndexChanged: {
        const direction=Math.sign(folderIndex-previousFolder)
        previousFolder=folderIndex
        bannerSpring.snapTo(reduceMotion ? 0 : direction)
        bannerSpring.retarget(0)
    }
    Physics.SpatialSpring { id: bannerSpring; reduceMotion: view.reduceMotion }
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
    property alias selected: controller.selected
    property alias folderIndex: controller.folderIndex
    property alias gameIndex: controller.gameIndex
    property alias folderOffset: controller.folderOffset
    property alias carouselOffset: controller.carouselOffset
    property alias focusZone: controller.focusZone
    property alias actionIndex: controller.actionIndex
    property alias tab: controller.tab
    property alias scroll: controller.scroll
    readonly property bool railFocused: controller.railFocused
    readonly property var folders: controller.folders
    readonly property var games: controller.games
    readonly property var game: controller.game
    readonly property var current: controller.current
    readonly property var awards: controller.awards
    readonly property var detail: controller.detail
    readonly property var achievementData: controller.achievementData
    readonly property string achievementError: controller.achievementError
    readonly property string toast: controller.toast
    property var hits: []
    property var hover: null
    property var imageStates: ({})
    property var imageDimensions: ({})
    readonly property real dpr: Math.max(1, Screen.devicePixelRatio)
    readonly property real rasterScale: Math.max(1, dpr*renderScale)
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
    function platformArtFor(folder) {
        const key=Model.platformArtKey(String(folder.id || "").replace(/^platform:/,""))
        return key ? Qt.resolvedUrl("../../assets/platforms/"+key+".png").toString() : ""
    }
    function coverFor(g) {
        return g ? Model.asset(settingsFor(g).icon || g.coverUrl || g.cover_url || g.cover_path || g.iconUrl || g.icon_url) : ""
    }
    readonly property var gridLayout: {
        const b=Renderer.bounds(width,height)
        return Renderer.layout(b.w,b.h)
    }
    readonly property bool frameHeaderActive: !selected
    readonly property real frameHeadingRight: heading.x + heading.width + 12
    readonly property real frameActionsLeft: !selected && !gridLayout.narrow ? actionsRow.x - 12 : 0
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
    function debugTargetRect(target) {
        if (!selected && focusZone !== 2) return browserLists.debugTargetRect(target)
        if (!selected && focusZone === 2 && actionIndex >= 4 && !gridLayout.narrow) {
            const item=headerButtons.itemAt(actionIndex-4)
            if (item) {
                const p=item.mapToItem(target,0,0)
                return Qt.rect(p.x,p.y,item.width,item.height)
            }
        }
        const hit=selected ? hits.find(h => h.action === "tab" && h.value === tab) :
            hits.find(h => h.action === ["detail","play","pin","editAssets","add","scrape","settings"][actionIndex])
        if (!hit) return null
        const p=view.mapToItem(target,hit.x,hit.y)
        return Qt.rect(p.x,p.y,hit.w,hit.h)
    }
    function assetGamepadPress(code) { assetEditor.gamepadPress(code) }
    readonly property var scene: ({
        toast:toast, hover:hover, selected:selected ? current : null, folders:folders, folderIndex:folderIndex, games:games,
        game:game, gameIndex:gameIndex, offset:carouselOffset, folderOffset:folderOffset, railFocused:railFocused, focusZone:focusZone, actionIndex:actionIndex, tab:tab, scroll:scroll,
        platformArtFor:platformArtFor,
        hero:heroFor(current), icon:iconFor(current), iconFor:iconFor, coverFor:coverFor,
        bg:current ? Model.asset(settingsFor(current).bg || current.bgUrl || current.bg_url) : "",
        bannerFit:settingsFor(current).bannerFit, bgFit:settingsFor(current).bgFit,
        iconSize:settingsFor(current).iconSize,
        iconFit:settingsFor(current).iconFit,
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
    LibraryController {
        id: controller
        backend: view.backend
        gridColumns: view.gridLayout.columns
        viewportHeight: view.height
        active: view.visible
        onCloseRequested: view.closeRequested()
        onManageRequested: function(mode) { view.manageRequested(mode) }
        onPinRequested: function(game) { view.pinRequested(game) }
        onEditRequested: view.editAssets()
    }
    Behavior on carouselOffset {
        enabled: controller.animateCarousel && !view.reduceMotion
        NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
    }
    Behavior on folderOffset {
        enabled: !view.reduceMotion
        NumberAnimation { duration: view.theme.tokens.motion.normal; easing.type: Easing.OutCubic }
    }
    function selectFolder(i) { controller.selectFolder(i) }
    function stepTab(delta) { controller.changeTab(controller.tab + delta) }
    function gamepadMove(dx,dy) { controller.gamepadMove(dx,dy) }
    function scrollBy(amount) { controller.scrollBy(amount) }
    function gamepadAccept() { controller.gamepadAccept() }
    function action(hit) { hover=null; controller.action(hit) }
    function back() { controller.back() }
    function favorite() { controller.favorite() }
    function showToast(message) { controller.showToast(message) }
    function overPlatformRail(y) {
        const b=Renderer.bounds(width,height)
        const l=Renderer.layout(b.w,b.h)
        return y>=b.y+l.railTop && y<=b.y+l.railTop+l.railHeight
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
        else if (e.key===Qt.Key_F && selected) controller.favorite()
        else if (e.key===Qt.Key_P && current) controller.launch()
        else if (e.key===Qt.Key_E && current) editAssets()
        else if (!selected && e.key===Qt.Key_M) manageRequested("add")
        else if (!selected && e.key===Qt.Key_S) manageRequested("scrape")
        else if (e.key===Qt.Key_Comma) manageRequested("settings")
        else { e.accepted=false; return }
        e.accepted=true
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
    Widgets.GameCover {
        readonly property var bounds: Renderer.bounds(view.width,view.height)
        readonly property var banner: Renderer.previewBanner(bounds.w,bounds.h,view.scene.iconSize)
        x: bounds.x+(banner ? banner.x : 0); y: bounds.y+(banner ? banner.y : 0)
        width: banner ? banner.w : 0; height: banner ? banner.h : 0
        visible: !view.selected && !!view.game && !!banner && ready
        source: view.heroFor(view.game)
        radius: 12
        contain: view.scene.bannerFit === "contain"
        parallaxEnabled: !view.reduceMotion
        parallax: bannerSpring.value
    }
    Rectangle {
        id: heading
        readonly property var bounds: Renderer.bounds(view.width,view.height)
        visible: !view.selected
        x: bounds.x + 12; y: 92
        width: Math.max(1,Math.min(
            view.gridLayout.narrow ? bounds.w-24 : actionsRow.x-x-80,
            headingTitle.implicitWidth + (view.game ? Math.min(420,gameTitleMetrics.advanceWidth)+14 : 0) + 24))
        height: 40
        color: "transparent"
        TextMetrics {
            id: gameTitleMetrics
            font: gameHeading.font
            text: gameHeading.text
        }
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
                width: Math.max(0,heading.width-headingTitle.width-38)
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
    LibraryBrowserLists {
        id: browserLists
        readonly property var bounds: Renderer.bounds(view.width, view.height)
        x: bounds.x
        y: bounds.y
        width: bounds.w
        height: bounds.h
        visible: !view.selected
        theme: view.theme
        reduceMotion: view.reduceMotion
        folders: view.folders
        games: view.games
        folderIndex: view.folderIndex
        gameIndex: view.gameIndex
        focusZone: view.focusZone
        railTop: view.gridLayout.railTop
        railHeight: view.gridLayout.railHeight
        tileSize: view.gridLayout.tile
        listTop: view.gridLayout.top
        listWidth: view.gridLayout.listWidth
        listHeight: view.gridLayout.bottom - view.gridLayout.top
        platformArtFor: view.platformArtFor
        coverFor: view.coverFor
        settingsFor: view.settingsFor
        onFolderChosen: function(index) { view.action({action:"folder",value:index}); view.forceActiveFocus() }
        onGameChosen: function(index) { view.action({action:"game",value:index}); view.forceActiveFocus() }
        onFolderStep: function(delta) { view.selectFolder(view.folderIndex + delta) }
    }
    Row {
        id: actionsRow
        visible: !view.selected && !view.gridLayout.narrow
        x: view.width - Renderer.bounds(view.width,view.height).x - 12 - width
        y: 94
        spacing: 8
        z: 3
        Repeater {
            id: headerButtons
            model: Renderer.headerActions()
            delegate: Rectangle {
                id: actionButton
                required property var modelData
                required property int index
                readonly property bool focused: view.focusZone === 2 && view.actionIndex === index + 4
                width: 96; height: 36; radius: 18
                color: actionButton.focused ? view.theme.colors.primary_container : view.theme.colors.surface_container_high
                border.width: actionButton.focused ? 2 : 0
                border.color: view.theme.colors.primary
                Text {
                    anchors.centerIn: parent
                    text: actionButton.modelData.label
                    color: actionButton.focused ? view.theme.colors.on_primary_container : view.theme.colors.on_surface
                    font.pixelSize: 14; font.weight: Font.DemiBold
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        view.action({action:actionButton.modelData.action})
                        view.forceActiveFocus()
                    }
                }
            }
        }
    }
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

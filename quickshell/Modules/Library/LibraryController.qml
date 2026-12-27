pragma ComponentBehavior: Bound
import QtQuick
import "LibraryModel.js" as Model

// Owns library selection and Dconsole requests independently of the canvas.
QtObject {
    id: controller
    required property var backend
    property int gridColumns: 1
    property real viewportHeight: 0
    property bool active: false
    signal closeRequested()
    signal manageRequested(string mode)
    signal pinRequested(var game)
    signal editRequested()
    property bool animateCarousel: true
    property Timer toastTimer: Timer { interval: 2600; onTriggered: controller.toast="" }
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
    readonly property var folders: Model.folders(backend.catalog || [])
    readonly property var games: folders[folderIndex] ? folders[folderIndex].games : []
    readonly property var game: games[gameIndex] || null
    readonly property var current: selected ? Object.assign({}, detail && detail.game ? detail.game : {}, selected) : game
    readonly property var awards: Model.achievements(achievementData || (detail && detail.cached_achievements))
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
        carouselOffset=Math.floor(gameIndex/Math.max(1,gridColumns))
    }
    onFoldersChanged: {
        if (!folders || !games) return
        folderIndex=Model.clamp(folderIndex,0,folders.length-1)
        folderOffset=folderIndex
        if (gameIndex>=games.length) {
            gameIndex=Math.max(0,games.length-1)
            carouselOffset=Math.floor(gameIndex/Math.max(1,gridColumns))
        }
    }
    onGridColumnsChanged: {
        carouselOffset=Math.floor(gameIndex/Math.max(1,gridColumns))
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
            const available=Math.max(40,viewportHeight-Math.min(viewportHeight*0.34,310)-130)
            scroll=Model.clamp(scroll+amount,0,Math.max(0,awards.length*54-available))
        } else if (!selected) selectGame(gameIndex+(amount>0 ? gridColumns : -gridColumns))
    }
    function gamepadMove(dx,dy) {
        if (selected) {
            if (dx) changeTab(tab+dx)
            if (dy) scrollBy(dy*54)
        } else if (focusZone===2) {
            const first=games.length ? 0 : 4
            if (dx) actionIndex=Model.clamp(actionIndex+dx,first,6)
            if (dy>0) focusZone=1
        } else if (railFocused) {
            if (dx) selectFolder(folderIndex+dx)
            if (dy>0) focusZone=0
            if (dy<0) { focusZone=2; actionIndex=games.length ? 0 : 4 }
        } else {
            if (dx) { focusZone=1; selectFolder(folderIndex+dx) }
            else if ((dy<0 && gameIndex===0) || !games.length) focusZone=1
            else if (dy) selectGame(gameIndex+dy)
        }
    }
    function gamepadAccept() {
        if (selected) launch()
        else if (focusZone===2) action({action:["detail","play","pin","editAssets","add","scrape","settings"][actionIndex]})
        else if (railFocused) focusZone=0
        else openDetail()
    }
    function action(h) {
        if (!h) return
        switch(h.action) {
        case "folder": focusZone=1; selectFolder(h.value); break
        case "game": {
            const already=gameIndex===h.value && focusZone===0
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
        case "editAssets": editRequested(); break
        case "settings": manageRequested("settings"); break
        }
    }
    property Connections backendConnections: Connections {
        target: controller.backend
        function onConnectedChanged() { if (controller.active && controller.backend.connected) controller.backend.refreshCatalog() }
        function onEventReceived(topic, payload) {
            if (controller.active && (topic==="library.synced" || topic.startsWith("session."))) controller.backend.refreshCatalog()
        }
        function onResponseReceived(id, action, data, error) {
            if (controller.detailRequest && id===controller.detailRequest && !error) {
                controller.detail=data
                if (!controller.achievementRequest && data && data.ra_match && data.ra_match.ra_game_id)
                    controller.achievementRequest=controller.backend.request("ra.game_achievements",{game_id:data.ra_match.ra_game_id})
            }
            if (controller.achievementRequest && id===controller.achievementRequest) {
                controller.achievementData=error ? null : data
                controller.achievementError=error || ""
            }
            if (controller.favoriteRequest && id===controller.favoriteRequest) {
                if (error) controller.showToast(error)
                else {
                    if (controller.selected && controller.selected.id===controller.favoriteGameId) {
                        const g=Object.assign({},controller.selected)
                        g.is_favorite=!(g.is_favorite || g.favorite)
                        if (g.favorite !== undefined) g.favorite=g.is_favorite
                        controller.selected=g
                        controller.showToast(g.is_favorite ? "Añadido a favoritos" : "Eliminado de favoritos")
                    }
                    controller.backend.refreshCatalog()
                }
            }
            if (action==="library.sync") {
                controller.showToast(error || "Biblioteca sincronizada")
                if (!error) controller.backend.refreshCatalog()
            }
            if (action==="library.launch" && error) controller.showToast(error)
        }
    }
}

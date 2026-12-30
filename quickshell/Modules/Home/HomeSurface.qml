pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../InternalApps.js" as Apps
import "../../Services/HomeLayout.js" as Home
import "../Library/LibraryModel.js" as LibraryModel

Item {
    id: surface
    required property var shellRoot
    required property var theme
    required property var preferences
    required property var services
    required property var backend
    function debugTargetRect(target) { return board.debugTargetRect(target) }
    property alias shelf: homeShelf
    readonly property real boardWidth: board.width
    readonly property real boardHeight: board.height
    readonly property real headingRight: Math.min(width-48, homeSubtitle.x+Math.min(homeSubtitle.implicitWidth,360)+24)
    required property bool glassMode
    property Item xrayBackdrop
    property Item surfaceBackdrop
    property var frameSettings: ({})
    signal editRequested(string tab)
    anchors.fill: parent
    readonly property var foregroundApp: Apps.descriptor(surface.shellRoot.contentPanel)
    opacity: foregroundApp && (foregroundApp.lifecycle === "hosted" || foregroundApp.lifecycle === "resident")
        ? 1-surface.shellRoot.contentProgress : 1
    enabled: surface.shellRoot.panel === ""
    readonly property var focusedTile: surface.shellRoot.widget(surface.shellRoot.selectedId)
    readonly property bool focusedGame: !surface.shellRoot.editing && focusedTile && focusedTile.type === "game"
    Text {
        id: homeHeading
        x: 60; y: 98
        text: surface.shellRoot.editing ? "Editar inicio" : parent.focusedGame ? "Biblioteca" : "Inicio"
        color: surface.theme.colors.on_surface; font.pixelSize: surface.theme.tokens.type.headline; font.weight: Font.Bold
    }
    Text {
        id: homeSubtitle
        x: homeHeading.x+homeHeading.implicitWidth+20; y: 111
        width: Math.max(0,Math.min(360,parent.width-x-36))
        text: surface.shellRoot.editing ? "Mueve los widgets a tu gusto" :
            parent.focusedGame ? ((parent.focusedTile.options || {}).title || "Juego") : "Tu espacio de juego"
        elide: Text.ElideRight
        color: surface.theme.colors.on_surface_variant; font.pixelSize: 17
    }
    Row {
        visible: surface.shellRoot.editing
        anchors.right: parent.right; anchors.rightMargin: 36; y: 98; spacing: 8
        ActionChip {
            visible: !surface.shellRoot.infiniteHome
            width: 174; height: 42
            theme: surface.theme; checked: true; icon: "grid"; label: "Configurar tabla"
            onTriggered: { surface.editRequested("grid") }
        }
        ActionChip {
            width: 100; height: 42
            theme: surface.theme; icon: "check"; label: "Listo"
            onTriggered: surface.shellRoot.setEditing(false)
        }
    }

    HomeBoard {
        id: board
        x: 36; y: 148
        width: parent.width-72-(surface.shellRoot.editing ? surface.shellRoot.shelfWidth+12 : 0)
        height: parent.height-228
        shellRoot: surface.shellRoot
        services: surface.services
        theme: surface.theme
        reduceMotion: surface.preferences.reduceMotion
        glassMode: surface.glassMode
        xrayBackdrop: surface.xrayBackdrop
        surfaceBackdrop: surface.surfaceBackdrop
        frameSettings: surface.frameSettings
        onSettingsRequested: function(id) {
            surface.shellRoot.selectedId=id
            surface.editRequested("element")
        }
    }
    HomeShelf {
        id: homeShelf
        visible: surface.shellRoot.editing
        x: board.x+board.width+12; y: board.y
        width: surface.shellRoot.shelfWidth; height: board.height
        theme: surface.theme
        catalog: surface.services.catalog
        games: surface.backend.catalog
        mode: surface.shellRoot.homeState.mode
        padFocused: surface.shellRoot.shelfFocused
        onAddWidget: function(type) { surface.shellRoot.addHomeItem(type,null) }
        onAddGame: function(game) {
            surface.shellRoot.addHomeItem("game",{gameId:game.id,title:game.title,
                iconUrl:LibraryModel.asset(game.coverUrl || game.cover_url || game.cover_path || game.iconUrl || game.icon_url),
                bannerUrl:LibraryModel.asset(game.bannerUrl || game.banner_url || game.hero_path || game.bgUrl)})
        }
        onAddGames: function(games) {
            let added=0
            for (const game of games) {
                if (surface.shellRoot.addHomeItem("game",{gameId:game.id,title:game.title,
                    iconUrl:LibraryModel.asset(game.coverUrl || game.cover_url || game.cover_path || game.iconUrl || game.icon_url),
                    bannerUrl:LibraryModel.asset(game.bannerUrl || game.banner_url || game.hero_path || game.bgUrl)})) {
                    homeShelf.removeSelection(game.id)
                    added++
                } else break
            }
            if (added) surface.shellRoot.notify(added+" juegos añadidos al inicio.")
        }
        onModeRequested: function(mode) { surface.shellRoot.setHomeMode(mode) }
        onPageRequested: function(dx,dy) { surface.shellRoot.goHomePage(dx,dy) }
        onMoveRequested: function(dx,dy) {
            if (surface.shellRoot.saveHome(Home.transfer(surface.shellRoot.homeState,surface.shellRoot.selectedId,dx,dy))) {
                surface.shellRoot.selectedId=surface.shellRoot.widgets[surface.shellRoot.widgets.length-1].id
                surface.shellRoot.revealSelected()
            }
            else surface.shellRoot.notify("La página de destino no tiene espacio.")
        }
        onSettingsRequested: { surface.editRequested("element") }
    }
    Row {
        id: homeHints
        x: 36; y: parent.height-56; spacing: 20
        visible: !surface.shellRoot.editing
        Text { text: "← ↑ ↓ → / Cruceta"; color: surface.theme.colors.primary; font.pixelSize: 17; font.weight: Font.DemiBold }
        Text { text: surface.shellRoot.editing ? "Mover" : "Navegar"; color: surface.theme.colors.on_surface_variant; font.pixelSize: 16 }
        Text { text: "Enter / A"; color: surface.theme.colors.primary; font.pixelSize: 16; font.weight: Font.DemiBold }
        Text { text: surface.shellRoot.editing ? "Guardar y salir" : "Abrir"; color: surface.theme.colors.on_surface_variant; font.pixelSize: 16 }
        Item {
            width: 110; height: 26
            Row {
                anchors.verticalCenter: parent.verticalCenter; spacing: 8
                Text { text: "E / X"; color: surface.theme.colors.primary; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { text: surface.shellRoot.editing ? "Listo" : "Editar"; color: surface.theme.colors.on_surface_variant; font.pixelSize: 16 }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: surface.shellRoot.setEditing(!surface.shellRoot.editing)
            }
        }
    }
    Row {
        x: 36; y: parent.height-56; spacing: 16
        visible: surface.shellRoot.editing
        Repeater {
            model: [surface.shellRoot.padMoving ? "Mover activo" : "Cruceta · Seleccionar","Start / M · Mover","Y / R · Tamaño","A · Ajustes","X / Tab · Panel"]
            delegate: Text {
                required property string modelData
                text: modelData
                color: surface.theme.colors.on_surface_variant
                font.pixelSize: 14
            }
        }
    }
    Row {
        anchors.right: parent.right; anchors.rightMargin: 36; y: parent.height-67; spacing: 4
        visible: !surface.shellRoot.editing && (surface.shellRoot.infiniteHome || surface.shellRoot.homeState.pages.length>1)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: surface.shellRoot.infiniteHome ? "Lienzo infinito" : "Página "+(surface.shellRoot.homeState.pageX+1)+", "+(surface.shellRoot.homeState.pageY+1)
            color: surface.theme.colors.on_surface_variant; font.pixelSize: 13
        }
        Repeater {
            model: [{t:"←",x:-1,y:0},{t:"→",x:1,y:0},{t:"↑",x:0,y:-1},{t:"↓",x:0,y:1}]
            delegate: Item {
                required property var modelData
                width: 38; height: 36
                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.t
                    color: surface.theme.colors.on_surface
                    font.pixelSize: 22
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: surface.shellRoot.goHomePage(parent.modelData.x,parent.modelData.y)
                }
            }
        }
    }
}

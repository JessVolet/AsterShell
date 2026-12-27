pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../Library/LibraryModel.js" as Library

Item {
    id: shelf
    required property var theme
    required property var catalog
    required property var games
    required property string mode
    property string category: "widgets"
    property string query: ""
    property int cursor: 0
    property bool padFocused: false
    property bool moving: false
    property bool layoutOptions: false
    property string platformFilter: ""
    readonly property var platforms: ["Todas"].concat(Array.from(new Set(games.map(function(g) { return g.platform || "Sin plataforma" }))).sort())
    onVisibleChanged: if (!visible) { layoutOptions=false; moving=false }
    readonly property bool searchFocused: search.activeFocus
    signal addWidget(string type)
    signal addGame(var game)
    signal addGames(var games)
    signal modeRequested(string mode)
    signal pageRequested(int dx, int dy)
    signal moveRequested(int dx, int dy)
    signal settingsRequested()
    readonly property var entries: category === "widgets"
        ? catalog.filter(function(x) { return x.type !== "game" && x.label.toLowerCase().includes(query.toLowerCase()) })
        : games.filter(function(x) {
            return (!platformFilter || platformFilter === "Todas" || (x.platform || "Sin plataforma") === platformFilter) &&
                String(x.title || "").toLowerCase().includes(query.toLowerCase())
        })

    function move(delta) {
        cursor=Math.max(0,Math.min(entries.length-1,cursor+delta))
        list.positionViewAtIndex(cursor,ListView.Contain)
    }
    function activate() {
        if (!entries.length) return
        if (category === "widgets") addWidget(entries[cursor].type)
        else addGame(entries[cursor])
    }
    function addSelected() {
        const selected=Object.values(gameGrid.selectedIds)
        if (selected.length) addGames(selected)
    }
    function removeSelection(id) { gameGrid.removeSelection(id) }
    onCategoryChanged: { cursor=0; query=""; search.text="" }
    onQueryChanged: cursor=0
    Rectangle {
        anchors.fill: parent; radius: 24
        color: shelf.theme.colors.surface_container
        border.width: shelf.padFocused ? 2 : 0; border.color: shelf.theme.colors.primary
    }
    Column {
        id: header
        x: 12; y: 14; width: parent.width-24; spacing: 6
        Text {
            text: "Organizar inicio"; color: shelf.theme.colors.on_surface
            font.pixelSize: 21; font.weight: Font.DemiBold
        }
        ActionChip {
            theme: shelf.theme
            label: shelf.mode === "pages" ? "Distribución · Páginas" : "Distribución · Infinita"
            checked: shelf.layoutOptions
            onTriggered: shelf.layoutOptions=!shelf.layoutOptions
        }
        Row {
            spacing: 4; visible: shelf.layoutOptions
            ActionChip {
                theme: shelf.theme; label: "Páginas"; checked: shelf.mode === "pages"
                onTriggered: shelf.modeRequested("pages")
            }
            ActionChip {
                theme: shelf.theme; label: "Infinita"; checked: shelf.mode === "infinite"
                onTriggered: shelf.modeRequested("infinite")
            }
        }
        Row {
            spacing: 4; visible: shelf.layoutOptions && shelf.mode === "pages"
            Repeater {
                model: [{t:"←",x:-1,y:0},{t:"→",x:1,y:0},{t:"↑",x:0,y:-1},{t:"↓",x:0,y:1}]
                delegate: ActionChip {
                    required property var modelData
                    width: 42; height: 42
                    theme: shelf.theme; label: modelData.t
                    onTriggered: {
                        if (shelf.moving) { shelf.moveRequested(modelData.x,modelData.y); shelf.moving=false }
                        else shelf.pageRequested(modelData.x,modelData.y)
                    }
                }
            }
        }
        ActionChip {
            visible: shelf.layoutOptions && shelf.mode === "pages"
            theme: shelf.theme; checked: shelf.moving
            label: shelf.moving ? "Elige destino" : "Mover a otra página"
            onTriggered: shelf.moving=!shelf.moving
        }
        Row {
            spacing: 4
            ActionChip {
                theme: shelf.theme; label: "Widgets"; checked: shelf.category === "widgets"
                onTriggered: shelf.category="widgets"
            }
            ActionChip {
                theme: shelf.theme; label: "Juegos"; checked: shelf.category === "games"
                onTriggered: shelf.category="games"
            }
        }
        ActionChip {
            visible: shelf.category === "games"
            theme: shelf.theme
            label: "Sistema · "+(shelf.platformFilter || "Todas")+" ›"
            onTriggered: {
                const i=shelf.platforms.indexOf(shelf.platformFilter || "Todas")
                shelf.platformFilter=shelf.platforms[(i+1)%shelf.platforms.length]
            }
        }
        Rectangle {
            width: parent.width; height: 38; radius: 12
            color: shelf.theme.colors.surface_container_high
            TextInput {
                id: search
                anchors.fill: parent; anchors.margins: 9
                verticalAlignment: TextInput.AlignVCenter
                color: shelf.theme.colors.on_surface
                font.pixelSize: 15
                onTextChanged: shelf.query=text
                Text {
                    visible: !search.text && !search.activeFocus
                    text: "Buscar…"; color: shelf.theme.colors.on_surface_variant
                    font.pixelSize: 15
                }
            }
        }
    }
    ListView {
        id: list
        visible: shelf.category === "widgets"
        x: 12; y: header.y+header.height+10
        width: parent.width-24; height: Math.max(0,parent.height-y-60)
        clip: true; spacing: 5
        model: shelf.entries
        delegate: Rectangle {
            id: entry
            required property var modelData
            required property int index
            width: list.width; height: 44; radius: 12
            readonly property bool gamepadFocusable: true
            function gamepadActivate() { shelf.cursor=entry.index; shelf.activate() }
            border.width: activeFocus ? 2 : 0
            border.color: shelf.theme.colors.primary
            color: shelf.padFocused && shelf.cursor === index ? shelf.theme.colors.primary_container :
                shelf.theme.colors.surface_container_high
            Rectangle {
                id: thumbnail
                x: 7; anchors.verticalCenter: parent.verticalCenter
                width: 32; height: 32; radius: 9
                color: shelf.theme.colors.secondary_container
                Image {
                    id: art
                    anchors.fill: parent; anchors.margins: 2
                    visible: shelf.category === "games" && status === Image.Ready
                    source: shelf.category === "games" ?
                        Library.asset(entry.modelData.coverUrl || entry.modelData.cover_url || entry.modelData.cover_path ||
                            entry.modelData.iconUrl || entry.modelData.icon_url) : ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
                Glyph {
                    anchors.centerIn: parent
                    visible: shelf.category !== "games" || art.status !== Image.Ready
                    name: shelf.category === "games" ? "library" :
                        entry.modelData.type === "layout" ? "grid" :
                        entry.modelData.type === "music" ? "audio" : entry.modelData.type
                    tint: shelf.theme.colors.on_secondary_container
                    width: 20; height: 20
                }
            }
            Text {
                x: thumbnail.x+thumbnail.width+8; anchors.verticalCenter: parent.verticalCenter
                width: parent.width-x-28
                text: entry.modelData.label || entry.modelData.title || "Juego"
                color: shelf.padFocused && shelf.cursor === entry.index ? shelf.theme.colors.on_primary_container : shelf.theme.colors.on_surface
                font.pixelSize: 15; elide: Text.ElideRight
            }
            Glyph {
                anchors.right: parent.right; anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                name: "expand"; rotation: 90; tint: shelf.theme.colors.primary
                width: 18; height: 18
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: { shelf.cursor=entry.index; shelf.activate() }
            }
        }
    }
    GamePickerGrid {
        id: gameGrid
        visible: shelf.category === "games"
        x: 12; y: header.y+header.height+10
        width: parent.width-24; height: Math.max(0,parent.height-y-106)
        theme: shelf.theme
        games: shelf.category === "games" ? shelf.entries : []
    }
    ActionChip {
        visible: shelf.category === "games"
        anchors.bottom: parent.bottom; anchors.bottomMargin: 56
        x: 12
        theme: shelf.theme
        label: "Añadir seleccionados ("+gameGrid.selectedCount+")"
        checked: gameGrid.selectedCount > 0
        onTriggered: shelf.addSelected()
    }
    ActionChip {
        anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.margins: 12
        theme: shelf.theme; label: "Ajustes del elemento"; icon: "settings"
        onTriggered: shelf.settingsRequested()
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../Library/LibraryModel.js" as Library

// Selection survives changes of platform and search.
GridView {
    id: grid
    required property var theme
    required property var games
    property var selectedIds: ({})
    readonly property int selectedCount: Object.keys(selectedIds).length
    cellWidth: Math.max(72,Math.floor(width/2))
    cellHeight: Math.round(cellWidth*1.28)+30
    clip: true
    cacheBuffer: cellHeight*2
    model: games
    function toggle(game) {
        const next=Object.assign({},selectedIds), key=String(game.id)
        if (next[key]) delete next[key]
        else next[key]=game
        selectedIds=next
    }
    function removeSelection(id) {
        const next=Object.assign({},selectedIds)
        delete next[String(id)]
        selectedIds=next
    }
    function clearSelection() { selectedIds=({}) }
    delegate: Item {
        id: tile
        required property var modelData
        required property int index
        readonly property bool chosen: !!grid.selectedIds[String(modelData.id)]
        readonly property bool gamepadFocusable: true
        function gamepadActivate() { grid.toggle(modelData) }
        onActiveFocusChanged: if (activeFocus) {
            grid.currentIndex=index
            grid.positionViewAtIndex(index,GridView.Contain)
        }
        width: grid.cellWidth; height: grid.cellHeight
        Rectangle {
            anchors.fill: parent; anchors.margins: 3; radius: 10
            color: tile.chosen ? grid.theme.colors.primary_container : grid.theme.colors.surface_container_high
            border.width: tile.activeFocus ? 3 : tile.chosen ? 2 : 0
            border.color: grid.theme.colors.primary
            Image {
                id: cover
                x: 5; y: 5; width: parent.width-10; height: parent.height-30
                source: Library.asset(tile.modelData.cover_path || tile.modelData.coverUrl || tile.modelData.iconUrl || tile.modelData.icon_url)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                sourceSize.width: 256
            }
            Glyph {
                visible: cover.status !== Image.Ready
                anchors.centerIn: cover
                name: "library"; tint: grid.theme.colors.on_surface_variant
                width: 24; height: 24
            }
            Text {
                x: 5; y: parent.height-24; width: parent.width-10
                text: tile.modelData.title || "Juego"
                font.pixelSize: 12; color: tile.chosen ? grid.theme.colors.on_primary_container : grid.theme.colors.on_surface
                elide: Text.ElideRight
            }
            Rectangle {
                visible: tile.chosen
                anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 4
                width: 22; height: 22; radius: 11; color: grid.theme.colors.primary
                Glyph { anchors.centerIn: parent; name: "check"; tint: grid.theme.colors.on_primary; width: 15; height: 15 }
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: { tile.forceActiveFocus(); grid.toggle(tile.modelData) }
        }
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                tile.gamepadActivate(); event.accepted=true
            }
        }
    }
}

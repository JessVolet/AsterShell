pragma ComponentBehavior: Bound
import QtQuick
import qs.DCommon.Widgets as Dux
import "../../Widgets" as Widgets
import "LibraryModel.js" as Model

// Native list surfaces keep labels and artwork at the output resolution.
Item {
    id: root
    required property var theme
    required property var folders
    required property var games
    required property var platformArtFor
    required property var coverFor
    required property var settingsFor
    property int folderIndex: 0
    property int gameIndex: 0
    property bool reduceMotion: false
    property int focusZone: 0
    property real railTop: 0
    property real railHeight: 0
    property real tileSize: 0
    property real listTop: 0
    property real listWidth: 0
    property real listHeight: 0
    signal folderChosen(int index)
    signal gameChosen(int index)
    signal folderStep(int delta)

    function debugTargetRect(target) {
        const item = focusZone === 1 ? rail.currentItem : focusZone === 0 ? list.currentItem : null
        if (!item) return null
        const p=item.mapToItem(target,0,0)
        return Qt.rect(p.x,p.y,item.width,item.height)
    }
    function forwardWheel(event) {
        const delta = event.angleDelta.y || event.pixelDelta.y
        if (delta) folderStep(delta < 0 ? 1 : -1)
    }

    Dux.DHorizontalList {
        id: rail
        y: root.railTop
        width: root.width
        height: root.railHeight
        model: root.folders
        currentIndex: root.folderIndex
        keyNavigationEnabled: false
        onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)
        delegate: Item {
            id: tile
            required property var modelData
            required property int index
            width: root.tileSize
            height: rail.height
            readonly property bool chosen: index === root.folderIndex
            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                radius: 18
                color: tile.chosen ? root.theme.colors.primary_container : root.theme.colors.surface
                border.width: tile.chosen && root.focusZone === 1 ? 2 : 0
                border.color: root.theme.colors.primary
            }
            Image {
                id: platformImage
                anchors.top: parent.top
                anchors.topMargin: 6
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.max(1, tile.width - 38)
                height: Math.max(1, tile.height - 40)
                source: root.platformArtFor(tile.modelData)
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                asynchronous: true
            }
            Widgets.Glyph {
                anchors.centerIn: platformImage
                visible: platformImage.status !== Image.Ready
                name: tile.index === 0 ? "clock" : tile.index === 1 ? "favorites" : "library"
                tint: tile.chosen ? root.theme.colors.on_primary_container : root.theme.colors.on_surface_variant
                iconSize: 38
            }
            Text {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 16
                text: tile.modelData.label
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: tile.chosen ? root.theme.colors.on_primary_container : root.theme.colors.on_surface
            }
            TapHandler {
                onTapped: root.folderChosen(tile.index)
            }
        }
    }

    Dux.DListView {
        id: list
        y: root.listTop
        width: root.listWidth
        height: root.listHeight
        clip: true
        model: root.games
        currentIndex: root.gameIndex
        keyNavigationEnabled: false
        showScrollBar: false
        fadeEdges: false
        rowFadeEnabled: false
        spacing: 6
        function revealSelection() {
            if (currentIndex < 0 || currentIndex >= count) return
            selectionMotion.stop()
            const start = contentY
            positionViewAtIndex(currentIndex, ListView.Center)
            const end = contentY
            if (!root.reduceMotion && Math.abs(end - start) > 1) {
                contentY = start
                selectionMotion.from = start
                selectionMotion.to = end
                selectionMotion.start()
            }
        }
        onCurrentIndexChanged: Qt.callLater(revealSelection)
        onModelChanged: Qt.callLater(revealSelection)
        onDraggingChanged: if (dragging) selectionMotion.stop()
        NumberAnimation {
            id: selectionMotion
            target: list
            property: "contentY"
            duration: 190
            easing.type: Easing.OutCubic
        }
        delegate: Item {
            id: row
            required property var modelData
            required property int index
            readonly property real artSize: Model.rowSize(modelData, width, root.settingsFor(modelData))
            readonly property bool chosen: index === root.gameIndex && root.focusZone === 0
            property real entrance: 1
            function enter() {
                delay.stop(); reveal.stop()
                if (root.reduceMotion) { entrance=1; return }
                entrance=0
                delay.interval=Math.min(root.theme.tokens.motion.normal,Math.max(0,index)*root.theme.tokens.motion.fast/6)
                delay.restart()
            }
            Component.onCompleted: enter()
            Connections {
                target: root
                function onFolderIndexChanged() { row.enter() }
            }
            Timer { id: delay; onTriggered: reveal.restart() }
            NumberAnimation {
                id: reveal; target: row; property: "entrance"
                to: 1; duration: root.theme.tokens.motion.normal; easing.type: Easing.OutCubic
            }
            opacity: entrance
            transform: Translate { y: root.reduceMotion ? 0 : (1-row.entrance)*10 }
            width: list.width
            height: Model.rowHeight(artSize) - list.spacing
            Rectangle {
                anchors.fill: parent
                radius: 14
                color: row.chosen ? root.theme.colors.primary_container : root.theme.colors.surface
                border.width: row.chosen ? 2 : 0
                border.color: root.theme.colors.primary
            }
            Widgets.GameCover {
                id: artwork
                radius: 10
                x: 7
                anchors.verticalCenter: parent.verticalCenter
                width: row.artSize
                height: row.artSize
                source: root.coverFor(row.modelData)
                contain: root.settingsFor(row.modelData).iconFit === "contain"
                Widgets.Glyph {
                    anchors.centerIn: parent
                    visible: !artwork.ready
                    name: "library"
                    tint: root.theme.colors.on_surface_variant
                    iconSize: Math.min(32, artwork.width)
                }
            }
            Column {
                x: artwork.x + artwork.width + 12
                width: Math.max(1, row.width - x - 8)
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Text {
                    width: parent.width
                    text: row.modelData.title || ""
                    elide: Text.ElideRight
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    color: row.chosen ? root.theme.colors.on_primary_container : root.theme.colors.on_surface
                }
                Text {
                    width: parent.width
                    readonly property int minutes: Math.floor(Math.max(0, Number(row.modelData.playtime_sec) || 0) / 60)
                    text: Math.floor(minutes / 60) + " h " + minutes % 60 + " min"
                    elide: Text.ElideRight
                    font.pixelSize: 13
                    color: row.chosen ? root.theme.colors.on_primary_container : root.theme.colors.on_surface_variant
                }
            }
            TapHandler { onTapped: root.gameChosen(row.index) }
        }
    }
}

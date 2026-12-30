pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: page
    required property var theme
    required property var backend
    property bool showBack: true
    signal backRequested()

    property var captures: []
    property var selected: null
    property var captureStatus: null
    property bool favoritesOnly: false
    property string errorText: ""
    property string listId: ""
    property string statusId: ""
    property string shotId: ""
    property string favoriteId: ""
    property int favoriteCaptureId: 0
    readonly property var detailScope: detailOverlay
    function moveGrid(dx,dy) {
        if (selected || !grid.currentItem || !grid.currentItem.activeFocus) return false
        const columns=Math.max(1,Math.floor(grid.width/200))
        const next=grid.currentIndex+dx+dy*columns
        if (next<0 || next>=captures.length) return false
        grid.currentIndex=next
        grid.positionViewAtIndex(next,GridView.Contain)
        if (grid.currentItem) grid.currentItem.forceActiveFocus()
        return true
    }
    readonly property bool connected: !!backend && backend.connected
    function refresh() {
        if (!connected) return
        listId = backend.request("vault.list", {favorite:favoritesOnly, limit:100})
        statusId = backend.request("capture.status")
    }
    function screenshot() {
        if (!connected || shotId || backend.isolated) return
        errorText = ""
        shotId = backend.request("capture.screenshot")
    }
    function toggleFavorite(capture) {
        if (!connected || !capture || favoriteId) return
        errorText = ""
        favoriteCaptureId = capture.id
        favoriteId = backend.request("vault.set_favorite", {capture_id:capture.id, favorite:!capture.is_favorite})
    }
    function fileUrl(path) {
        if (!path || !String(path).startsWith("/")) return ""
        return "file://" + String(path).split("/").map(part => encodeURIComponent(part)).join("/")
    }
    function preview(capture, large) {
        if (!capture || !capture.local_exists) return ""
        return fileUrl(large && capture.kind === "screenshot" ? capture.path :
            capture.thumb_path || (capture.kind === "screenshot" ? capture.path : ""))
    }
    function dateLabel(value) {
        if (!value) return ""
        const n = Number(value)
        const d = new Date(n < 100000000000 ? n * 1000 : n)
        return isNaN(d.getTime()) ? "" : Qt.formatDateTime(d, "dd MMM yyyy · HH:mm")
    }
    onVisibleChanged: if (visible) refresh()
    onConnectedChanged: {
        if (connected && visible) refresh()
        else if (!connected) {
            captures = []; selected = null; captureStatus = null
            listId = ""; statusId = ""; shotId = ""; favoriteId = ""
        }
    }
    Component.onCompleted: if (visible) refresh()
    Connections {
        target: page.backend
        function onResponseReceived(id, action, data, error) {
            if (id === page.listId) {
                page.listId = ""
                if (error) page.errorText = error
                else {
                    page.captures = Array.isArray(data) ? data : []
                    if (page.selected) {
                        const match = page.captures.find(c => c.id === page.selected.id)
                        page.selected = match || null
                    }
                }
            } else if (id === page.statusId) {
                page.statusId = ""
                if (!error) page.captureStatus = data
                else page.errorText = error
            } else if (id === page.shotId) {
                page.shotId = ""
                if (error) page.errorText = error
                else page.refresh()
            } else if (id === page.favoriteId) {
                page.favoriteId = ""
                if (error) page.errorText = error
                else {
                    if (page.selected && page.selected.id === page.favoriteCaptureId) {
                        const updated = Object.assign({}, page.selected, {is_favorite:!page.selected.is_favorite})
                        page.selected = updated
                    }
                    page.refresh()
                }
            }
        }
        function onEventReceived(topic, payload) {
            if (page.visible && (topic.startsWith("vault.") || topic === "capture.screenshot"))
                page.refresh()
        }
    }

    Rectangle {
        id: back
        visible: page.showBack
        x: 24; y: 20; width: 52; height: 52; radius: 26
        readonly property bool gamepadFocusable: !page.selected
        function gamepadActivate() { page.backRequested() }
        border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.primary
        color: page.theme.colors.surface_container_high
        Text { anchors.centerIn: parent; text: "‹"; font.pixelSize: 34; color: page.theme.colors.on_surface }
        MouseArea { anchors.fill: parent; onClicked: back.gamepadActivate() }
    }
    Text {
        x: page.showBack ? 90 : 24; y: 26; text: "Capturas"
        font.pixelSize: 28; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
    }
    Row {
        id: toolbar
        x: 24; y: 90; spacing: 8
        Repeater {
            model: ["Todas", "Favoritas", "Actualizar", "Capturar"]
            delegate: Rectangle {
                id: chip
                required property string modelData
                readonly property bool available: modelData === "Todas" || modelData === "Favoritas" ||
                    (page.connected && (modelData !== "Capturar" || (!page.shotId && !page.backend.isolated)))
                readonly property bool gamepadFocusable: available && !page.selected
                readonly property bool chosen: (modelData === "Todas" && !page.favoritesOnly) ||
                    (modelData === "Favoritas" && page.favoritesOnly)
                function gamepadActivate() {
                    if (!available) return
                    if (modelData === "Todas" || modelData === "Favoritas") {
                        page.favoritesOnly = modelData === "Favoritas"
                        page.errorText = ""
                        page.refresh()
                    } else if (modelData === "Actualizar") {
                        page.errorText = ""; page.refresh()
                    } else page.screenshot()
                }
                width: label.implicitWidth + 28; height: 42; radius: 21
                color: chosen ? page.theme.colors.primary : page.theme.colors.secondary_container
                opacity: available ? 1 : 0.5
                border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.on_surface
                Text {
                    id: label
                    anchors.centerIn: parent; text: chip.modelData; font.pixelSize: 16
                    color: chip.chosen ? page.theme.colors.on_primary : page.theme.colors.on_secondary_container
                }
                MouseArea { anchors.fill: parent; enabled: chip.available; onClicked: chip.gamepadActivate() }
            }
        }
    }
    Text {
        id: status
        x: 24; y: 144; width: parent.width-48
        text: !page.connected ? "Dconsole no está conectado." :
            page.errorText || (page.shotId ? "Capturando…" :
            page.backend.isolated ? "Captura directa desactivada en sesión aislada." :
            page.captures.length === 0 ? "No hay capturas para mostrar." : page.captures.length + " capturas" +
            (page.captureStatus && page.captureStatus.recording ? " · Grabando" : ""))
        font.pixelSize: 15; color: page.theme.colors.on_surface_variant
        wrapMode: Text.WordWrap
    }
    GridView {
        id: grid
        x: 24; y: status.y + status.height + 14
        width: parent.width-48; height: Math.max(0, parent.height-y-20)
        clip: true
        cellWidth: Math.max(1, width / Math.max(1, Math.floor(width / 200)))
        cellHeight: 164
        model: page.captures
        delegate: Item {
            id: tile
            required property var modelData
            required property int index
            width: grid.cellWidth; height: grid.cellHeight
            readonly property bool gamepadFocusable: !page.selected
            function gamepadActivate() { page.selected = modelData }
            onActiveFocusChanged: if (activeFocus) {
                grid.currentIndex=index
                grid.positionViewAtIndex(index, GridView.Contain)
            }
            Rectangle {
                anchors.fill: parent; anchors.rightMargin: 10; anchors.bottomMargin: 10
                radius: 16; color: page.theme.colors.surface_container_high
                border.width: tile.activeFocus ? 2 : 0; border.color: page.theme.colors.primary
                clip: true
                Item {
                    x: 6; y: 6; width: parent.width-12; height: parent.height-48
                    Image {
                        id: thumbnail
                        anchors.fill: parent
                        source: page.preview(tile.modelData, false)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        sourceSize.width: 480
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: thumbnail.status !== Image.Ready
                        text: tile.modelData.kind === "screenshot" ? "Sin vista previa" : "Vídeo"
                        color: page.theme.colors.on_surface_variant; font.pixelSize: 14
                    }
                }
                Text {
                    x: 12; y: parent.height-37; width: parent.width-24
                    text: (tile.modelData.is_favorite ? "★  " : "") + (tile.modelData.game_title_snapshot || tile.modelData.kind)
                    elide: Text.ElideRight; font.pixelSize: 15; color: page.theme.colors.on_surface
                }
                MouseArea { anchors.fill: parent; onClicked: tile.gamepadActivate() }
            }
        }
    }
    Rectangle {
        id: detailOverlay
        anchors.fill: parent
        visible: !!page.selected
        color: Qt.alpha(page.theme.colors.scrim, 0.75)
        MouseArea { anchors.fill: parent }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width-48, 680); height: Math.min(parent.height-48, 490)
            radius: 24; color: page.theme.colors.surface_container_high
            Image {
                x: 16; y: 16; width: parent.width-32; height: Math.max(1,parent.height-110)
                source: page.preview(page.selected, true)
                fillMode: Image.PreserveAspectFit; asynchronous: true
            }
            Text {
                x: 20; y: parent.height-88; width: parent.width-40
                text: page.selected ? (page.selected.game_title_snapshot || page.selected.kind) + " · " + page.dateLabel(page.selected.created_at) : ""
                color: page.theme.colors.on_surface; font.pixelSize: 16; elide: Text.ElideRight
            }
            Row {
                x: 20; y: parent.height-54; spacing: 8
                Repeater {
                    id: detailActions
                    model: ["Cerrar", "Favorita"]
                    delegate: Rectangle {
                        id: action
                        required property string modelData
                        readonly property bool gamepadFocusable: !!page.selected
                        function gamepadActivate() {
                            if (modelData === "Cerrar") page.selected = null
                            else page.toggleFavorite(page.selected)
                        }
                        width: 110; height: 38; radius: 19
                        color: page.theme.colors.secondary_container
                        border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.primary
                        Text {
                            anchors.centerIn: parent
                            text: action.modelData === "Favorita" && page.selected && page.selected.is_favorite ? "★ Favorita" : action.modelData
                            color: page.theme.colors.on_secondary_container; font.pixelSize: 15
                        }
                        MouseArea { anchors.fill: parent; onClicked: action.gamepadActivate() }
                    }
                }
            }
        }
    }
    onSelectedChanged: if (selected) Qt.callLater(function() {
        const action=detailActions.itemAt(0)
        if (page.selected && action) action.forceActiveFocus()
    })
}

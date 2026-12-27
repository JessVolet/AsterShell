pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/GridLayout.js" as Grid
import "../../Services/HomeLayout.js" as Home

// Owns drag and resize previews. Layout changes are committed on release.
QtObject {
    id: editor
    required property var shell
    required property var home
    required property real boardWidth
    required property real boardHeight
    property bool resizing: false
    property int resizeW: 1
    property int resizeH: 1
    property string dragId: ""
    property real dragOffsetX: 0
    property real dragOffsetY: 0
    property real dragPointerX: 0
    property real dragPointerY: 0
    property int previewX: -1
    property int previewY: -1
    property bool previewValid: false

    function cancel() {
        resizing = false
        dragId = ""
        previewValid = false
    }
    function resizeSelected(w, h) {
        const item = home.widget(shell.selectedId)
        if (!item) return
        const x = home.infiniteHome ? item.x : Math.min(item.x, home.layoutState.columns - w)
        const y = home.infiniteHome ? item.y : Math.min(item.y, home.layoutState.rows - h)
        const next = home.infiniteHome
            ? Home.changeWorld(home.layoutState, item.id, x, y, w, h)
            : Grid.change(home.layoutState, item.id, x, y, w, h)
        if (!home.editorResult(next)) shell.notify("Ese tamaño no cabe en la cuadrícula.")
    }
    function beginDrag(id, px, py, ox, oy) {
        shell.selectedId = id
        dragId = id
        dragOffsetX = ox
        dragOffsetY = oy
        previewValid = false
    }
    function updateDrag(px, py) {
        const item = home.widget(dragId)
        if (!item) return
        dragPointerX = px
        dragPointerY = py
        previewX = Math.max(0, Math.min((home.infiniteHome ? Home.WORLD_LIMIT : home.layoutState.columns) - item.w,
            Math.round((px - dragOffsetX) / (shell.cellW + shell.gap) + shell.homePanX)))
        previewY = Math.max(0, Math.min((home.infiniteHome ? Home.WORLD_LIMIT : home.layoutState.rows) - item.h,
            Math.round((py - dragOffsetY) / (shell.cellH + shell.gap) + shell.homePanY)))
        previewValid = home.infiniteHome || Grid.change(home.layoutState, dragId, previewX, previewY, item.w, item.h) !== null
    }
    function endDrag(cancelled) {
        const item = home.widget(dragId)
        if (!cancelled && item && previewValid)
            home.saveLayout(home.infiniteHome
                ? Home.changeWorld(home.layoutState, dragId, previewX, previewY, item.w, item.h)
                : Grid.change(home.layoutState, dragId, previewX, previewY, item.w, item.h))
        dragId = ""
        previewValid = false
    }
    function updateResize(px, py) {
        const item = home.widget(shell.selectedId)
        if (!item) return
        resizeW = Math.max(1, Math.min((home.infiniteHome ? Home.WORLD_LIMIT : home.layoutState.columns) - item.x,
            Math.round(px / (shell.cellW + shell.gap) + shell.homePanX) - item.x))
        resizeH = Math.max(1, Math.min((home.infiniteHome ? Home.WORLD_LIMIT : home.layoutState.rows) - item.y,
            Math.round(py / (shell.cellH + shell.gap) + shell.homePanY) - item.y))
    }
    function startResize(id) {
        shell.selectedId = id
        shell.padMoving = false
        const item = home.widget(id)
        if (item) {
            resizeW = item.w
            resizeH = item.h
            resizing = true
        }
    }
    function finishResize(cancelled) {
        if (!cancelled && resizing) resizeSelected(resizeW, resizeH)
        resizing = false
    }
    property Timer autoPan: Timer {
        interval: 30
        repeat: true
        running: editor.home.infiniteHome && editor.dragId !== ""
        onTriggered: {
            const dx = editor.dragPointerX < 24 ? -0.12 : editor.dragPointerX > editor.boardWidth - 24 ? 0.12 : 0
            const dy = editor.dragPointerY < 24 ? -0.12 : editor.dragPointerY > editor.boardHeight - 24 ? 0.12 : 0
            if (dx || dy) {
                editor.shell.panHome(dx, dy, true)
                editor.updateDrag(editor.dragPointerX, editor.dragPointerY)
            }
        }
    }
}

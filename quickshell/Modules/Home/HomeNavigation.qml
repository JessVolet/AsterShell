pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/GridLayout.js" as Grid
import "../../Services/HomeLayout.js" as Home

// Coordinates selection, page navigation and viewport gestures for Inicio.
QtObject {
    id: navigation
    required property var shell
    required property var home
    property real swipeX: 0
    property real swipeY: 0
    property real wheelStamp: 0
    signal pageTransitionRequested(int dx, int dy)

    function goPage(dx, dy) {
        if (home.infiniteHome) {
            pan(dx * shell.viewColumns, dy * shell.viewRows, shell.editing)
            return
        }
        const state = home.homeState
        const next = Home.go(state, state.pageX + dx, state.pageY + dy, shell.editing)
        if (next && (next.pageX !== state.pageX || next.pageY !== state.pageY) && home.saveHome(next)) {
            shell.homePanX = 0
            shell.homePanY = 0
            pageTransitionRequested(dx, dy)
        }
    }

    function pan(dx, dy, extend) {
        if (!home.infiniteHome) return
        let maxX = Math.max(0, home.layoutState.columns - shell.viewColumns)
        let maxY = Math.max(0, home.layoutState.rows - shell.viewRows)
        if (extend && ((dx > 0 && shell.homePanX + dx > maxX) || (dy > 0 && shell.homePanY + dy > maxY))) {
            const grown = Home.grow(home.layoutState,
                Math.ceil(shell.homePanX + dx + shell.viewColumns),
                Math.ceil(shell.homePanY + dy + shell.viewRows))
            if (grown && home.saveLayout(grown)) {
                maxX = grown.columns - shell.viewColumns
                maxY = grown.rows - shell.viewRows
            }
        }
        shell.homePanX = Math.max(0, Math.min(maxX, shell.homePanX + dx))
        shell.homePanY = Math.max(0, Math.min(maxY, shell.homePanY + dy))
    }

    function revealSelected() {
        if (!home.infiniteHome) return
        const item = home.widget(shell.selectedId)
        if (!item) return
        shell.homePanX = Math.max(0, Math.min(home.layoutState.columns - shell.viewColumns,
            item.x < shell.homePanX ? item.x :
            item.x + item.w > shell.homePanX + shell.viewColumns ? item.x + item.w - shell.viewColumns : shell.homePanX))
        shell.homePanY = Math.max(0, Math.min(home.layoutState.rows - shell.viewRows,
            item.y < shell.homePanY ? item.y :
            item.y + item.h > shell.homePanY + shell.viewRows ? item.y + item.h - shell.viewRows : shell.homePanY))
    }

    function direction(dx, dy) {
        if (shell.panel !== "" || shell.editorOpen) return
        const item = home.widget(shell.selectedId)
        if (!item) {
            if (!shell.editing) goPage(dx, dy)
            return
        }
        if (shell.editing && shell.resizing) {
            shell.resizeW = Math.max(1, Math.min(home.infiniteHome ? Math.min(20, Home.WORLD_LIMIT - item.x) : home.layoutState.columns - item.x, shell.resizeW + dx))
            shell.resizeH = Math.max(1, Math.min(home.infiniteHome ? Math.min(20, Home.WORLD_LIMIT - item.y) : home.layoutState.rows - item.y, shell.resizeH + dy))
        } else if (shell.editing && shell.padMoving) {
            const next = home.infiniteHome
                ? Home.changeWorld(home.layoutState, item.id, item.x + dx, item.y + dy, item.w, item.h)
                : Grid.change(home.layoutState, item.id, item.x + dx, item.y + dy, item.w, item.h)
            home.saveLayout(next)
            revealSelected()
        } else {
            const next = Grid.neighbor(home.widgets, shell.selectedId, dx, dy)
            if (!shell.editing && next === shell.selectedId) goPage(dx, dy)
            else {
                shell.selectedId = next
                revealSelected()
            }
        }
    }

    function swipe(dx, dy) {
        if (home.infiniteHome) {
            pan(-dx / (shell.cellW + shell.gap), -dy / (shell.cellH + shell.gap), true)
            return
        }
        swipeX += dx
        swipeY += dy
        if (Math.max(Math.abs(swipeX), Math.abs(swipeY)) > 55) {
            const horizontal = Math.abs(swipeX) > Math.abs(swipeY)
            if (Date.now() - wheelStamp > 450) {
                goPage(horizontal ? (swipeX < 0 ? 1 : -1) : 0, horizontal ? 0 : (swipeY < 0 ? 1 : -1))
                wheelStamp = Date.now()
            }
            swipeX = 0
            swipeY = 0
        }
    }

    function wheel(dx, dy) {
        if (home.infiniteHome) pan(dx / (shell.cellW + shell.gap), dy / (shell.cellH + shell.gap), true)
        else if (Date.now() - wheelStamp > 300) {
            goPage(dx ? (dx > 0 ? 1 : -1) : 0, dx ? 0 : (dy > 0 ? 1 : -1))
            wheelStamp = Date.now()
        }
    }
}

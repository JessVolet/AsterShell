pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/GridLayout.js" as Grid
import "../../Services/HomeLayout.js" as Home

// Owns the persisted home layout. The shell supplies selection and editor feedback.
QtObject {
    id: controller
    required property var shell
    required property var settings
    required property var systemData
    required property var editor

    property var homeState: Home.initial(Grid.fresh())
    readonly property var layoutState: Home.current(homeState)
    readonly property var widgets: layoutState.items
    readonly property bool infiniteHome: homeState.mode === "infinite"

    function widget(id) {
        return widgets.find(function(w) { return w.id === id }) || null
    }
    function loadLayout() {
        homeState = Home.restore(settings.layoutJson, systemData.catalog)
        if (!widget(shell.selectedId)) shell.selectedId = widgets.length ? widgets[0].id : ""
    }
    function saveHome(next) {
        if (!next) return false
        homeState = next
        settings.layoutJson = JSON.stringify(next)
        if (!widget(shell.selectedId)) shell.selectedId = widgets.length ? widgets[0].id : ""
        return true
    }
    function saveLayout(next) {
        if (!next || !Grid.valid(next, systemData.catalog)) return false
        return saveHome(Home.replace(homeState, next, systemData.catalog))
    }
    function setHomeMode(mode) {
        if (!saveHome(Home.mode(homeState, mode))) {
            shell.notify("Las páginas exceden el tamaño del lienzo.")
            return
        }
        shell.homePanX = 0
        shell.homePanY = 0
        shell.resizing = false
    }
    function addHomeItem(type, options) {
        let next = infiniteHome
            ? Home.addWorld(layoutState, type, systemData.catalog, shell.homePanX, shell.homePanY)
            : Grid.add(layoutState, type, systemData.catalog)
        if (!next) {
            editor.errorText = "No hay espacio disponible en esta página."
            shell.notify(editor.errorText)
            return false
        }
        const added = next.items[next.items.length - 1]
        if (options) next = Grid.update(next, added.id, options, added.style)
        if (!saveLayout(next)) return false
        shell.selectedId = added.id
        if (infiniteHome) {
            shell.homePanX = Math.max(0, Math.min(next.columns-shell.viewColumns, added.x))
            shell.homePanY = Math.max(0, Math.min(next.rows-shell.viewRows, added.y))
        }
        editor.errorText = ""
        return true
    }
    function editorResult(next) {
        if (!saveLayout(next)) {
            editor.errorText = "No hay espacio para ese cambio. Amplía la cuadrícula o libera espacio."
            return false
        }
        editor.errorText = ""
        return true
    }
}

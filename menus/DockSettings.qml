pragma ComponentBehavior: Bound
import QtQuick
import "../components"
import "../system/DockModel.js" as Dock

Column {
    id: settings
    required property var theme
    required property var preferences
    signal textEntryRequested(var field, string value, bool secret)
    spacing: 8
    readonly property var entries: {
        if (!preferences.dockJson) return Dock.defaults()
        try { return Dock.normalize(JSON.parse(preferences.dockJson)) }
        catch (error) { return Dock.defaults() }
    }
    function save(items) { preferences.dockJson=JSON.stringify(Dock.normalize(items)) }
    function change(index, delta) {
        const items=entries.slice(), target=index+delta
        if (target<0 || target>=items.length) return
        const item=items[index]; items[index]=items[target]; items[target]=item
        save(items)
    }
    function remove(index) {
        const items=entries.slice(); items.splice(index,1); save(items)
    }
    function addApplication() {
        const id=desktop.text.trim()
        if (!/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(id)) return
        save(entries.concat([{label:id,icon:"grid",desktopId:id,action:"launch"}]))
        desktop.text=""
    }
    Text {
        text: "Dock"; color: settings.theme.colors.on_surface
        font.pixelSize: 20; font.weight: Font.DemiBold
    }
    Repeater {
        model: settings.entries
        delegate: Row {
            id: row
            required property var modelData
            required property int index
            spacing: 4
            Text {
                width: Math.max(60,settings.width-150)
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.label; elide: Text.ElideRight
                color: settings.theme.colors.on_surface; font.pixelSize: 15
            }
            ActionChip {
                width: 42; theme: settings.theme; label: "↑"
                onTriggered: settings.change(row.index,-1)
            }
            ActionChip {
                width: 42; theme: settings.theme; label: "↓"
                onTriggered: settings.change(row.index,1)
            }
            ActionChip {
                width: 42; theme: settings.theme; label: "×"
                onTriggered: settings.remove(row.index)
            }
        }
    }
    Text {
        text: "ID de aplicación .desktop"; color: settings.theme.colors.on_surface_variant
        font.pixelSize: 14
    }
    Rectangle {
        width: settings.width; height: 42; radius: 12
        color: settings.theme.colors.surface_container_high
        border.width: desktop.activeFocus ? 2 : 0; border.color: settings.theme.colors.primary
        TextInput {
            id: desktop
            anchors.fill: parent; anchors.margins: 10
            color: settings.theme.colors.on_surface; font.pixelSize: 16
            clip: true; activeFocusOnTab: true
            readonly property bool gamepadFocusable: true
            function gamepadActivate() { settings.textEntryRequested(desktop,text,false) }
            function applyVirtualText(value) { text=value }
        }
    }
    Row {
        spacing: 8
        ActionChip { theme: settings.theme; label: "Añadir aplicación"; onTriggered: settings.addApplication() }
        ActionChip { theme: settings.theme; label: "Restaurar"; onTriggered: settings.preferences.dockJson="" }
    }
}

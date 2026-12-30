pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: grid
    required property var theme
    required property var model
    property string grabbedId: ""
    readonly property int columns: width < 400 ? 1 : 2
    readonly property int rows: Math.max(1,Math.ceil((model ? model.length : 0)/columns))
    property bool editMode: false
    property string dragId: ""
    property int dragTarget: -1
    signal toggled(string id)
    signal expanded(string id)
    signal focused(string key)
    signal moved(int from, int to)
    function tileRect(id, target) {
        for (let i=0; i<repeater.count; ++i) {
            const item=repeater.itemAt(i)
            if (item && item.tileData.id === id) {
                const p=item.mapToItem(target,0,0)
                return Qt.rect(p.x,p.y,item.width,item.height)
            }
        }
        return Qt.rect(0,0,0,0)
    }
    Grid {
        anchors.fill: parent
        columns: grid.columns; spacing: 12
        Repeater {
            id: repeater
            model: grid.model
            delegate: QuickTileItem {
                id: tile
                required property var modelData
                tileData: modelData
                theme: grid.theme
                width: Math.max(0,(grid.width-12*(grid.columns-1))/grid.columns)
                height: Math.max(0,(grid.height-12*(grid.rows-1))/grid.rows)
                editMode: grid.editMode
                grabbed: grid.grabbedId === tileData.id || grid.dragId === tileData.id
                dropTarget: grid.dragId !== "" && grid.dragTarget === index
                required property int index
                onToggled: grid.toggled(tileData.id)
                onExpandRequested: grid.expanded(tileData.id)
                onFocused: function(key) { grid.focused(key) }
                onDragMoved: function(x,y) {
                    const p=grid.mapFromItem(null,x,y)
                    const col=Math.max(0,Math.min(grid.columns-1,Math.floor(p.x/(grid.width/grid.columns))))
                    const row=Math.max(0,Math.min(grid.rows-1,Math.floor(p.y/(grid.height/grid.rows))))
                    grid.dragId=tile.tileData.id
                    grid.dragTarget=row*grid.columns+col
                }
                onDragFinished: {
                    const from=grid.model.findIndex(function(t) { return t.id === tile.tileData.id })
                    const to=grid.dragTarget
                    grid.dragId=""; grid.dragTarget=-1
                    if (from >= 0 && to >= 0 && from !== to) grid.moved(from,to)
                }
            }
        }
    }
}

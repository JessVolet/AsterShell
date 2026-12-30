import QtQuick

// Shared by the frame and hosted apps. Entries are registered by FrameDock.
QtObject {
    id: registry
    property Item coordinateSpace
    property real revision: 0
    property var entries: []
    readonly property var surfaces: {
        const active=entries.map(function(entry) { return entry.dock }).filter(Boolean)
        const exclusive=active.filter(function(d) { return d.exclusive })
        if (!exclusive.length) return active
        const priority=Math.max.apply(null,exclusive.map(function(d) { return d.priority }))
        return exclusive.filter(function(d) { return d.priority === priority })
    }
    function add(entry) {
        if (entries.indexOf(entry) < 0) entries=entries.concat([entry])
    }
    function remove(entry) { entries=entries.filter(function(e) { return e !== entry }) }
}

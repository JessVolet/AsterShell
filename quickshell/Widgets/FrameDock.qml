pragma ComponentBehavior: Bound
import QtQuick

// Opt in to joining a visual surface to a nearby edge of the Frame.
// The target remains interactive in its original parent.
QtObject {
    id: dockItem
    property var registry
    property Item target
    property string side: "auto" // top, bottom, left, right or auto
    property real maxGap: 24
    property real padding: 6
    property bool enabled: true
    property bool exclusive: false
    property int priority: 0
    readonly property var dock: {
        if (!enabled || !registry || !registry.coordinateSpace || !target || !target.visible ||
                target.width <= 0 || target.height <= 0) return null
        // Track geometry and animated host transforms as well as the target.
        const revision=registry.revision
        const x=target.x, y=target.y, w=target.width, h=target.height
        const space=registry.coordinateSpace
        const sw=space.width, sh=space.height
        const rect=target.mapToItem(space,0,0,w,h)
        return {side:side,maxGap:maxGap,padding:padding,exclusive:exclusive,priority:priority,
            x:rect.x,y:rect.y,width:rect.width,height:rect.height}
    }
    Component.onCompleted: if (registry) registry.add(dockItem)
    Component.onDestruction: if (registry) registry.remove(dockItem)
}

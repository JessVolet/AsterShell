pragma ComponentBehavior: Bound
import QtQuick

// Animate only focus-driven reveals. Touch and wheel scrolling remain direct.
Flickable {
    id: view
    property bool reduceMotion: false
    property int focusScrollMs: 190
    function revealFocusItem(item) {
        if (!item || contentHeight <= height) return
        const top=item.mapToItem(contentItem,0,0).y
        const bottom=top+item.height
        const limit=Math.max(0,contentHeight-height)
        let destination=scrollMotion.running ? scrollMotion.to : contentY
        if (top < destination+8) destination=top-8
        else if (bottom > destination+height-8) destination=bottom-height+8
        else return
        destination=Math.max(0,Math.min(limit,destination))
        scrollMotion.stop()
        if (reduceMotion) contentY=destination
        else {
            scrollMotion.from=contentY
            scrollMotion.to=destination
            scrollMotion.start()
        }
    }
    onDraggingChanged: if (dragging) scrollMotion.stop()
    onFlickingChanged: if (flicking) scrollMotion.stop()
    onReduceMotionChanged: if (reduceMotion && scrollMotion.running) {
        const destination=scrollMotion.to
        scrollMotion.stop()
        contentY=destination
    }
    NumberAnimation {
        id: scrollMotion
        target: view
        property: "contentY"
        duration: view.focusScrollMs
        easing.type: Easing.OutCubic
    }
}

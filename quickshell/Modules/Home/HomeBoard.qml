pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"

Item {
    id: board
    required property var shellRoot
    required property var services
    required property var theme
    property bool reduceMotion: false
    property bool glassMode: false
    signal settingsRequested(string id)
    clip: true
    MouseArea {
        anchors.fill: parent
        property real lastX: 0
        property real lastY: 0
        onPressed: function(mouse) { lastX=mouse.x; lastY=mouse.y; shellRoot.swipeX=0; shellRoot.swipeY=0 }
        onPositionChanged: function(mouse) {
            if (pressed) {
                shellRoot.boardSwipe(mouse.x-lastX,mouse.y-lastY)
                lastX=mouse.x; lastY=mouse.y
            }
        }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: function(event) {
            const d=event.angleDelta.x || event.angleDelta.y ? event.angleDelta : event.pixelDelta
            if (!d.x && !d.y) return
            const horizontal=(event.modifiers & Qt.ShiftModifier)!==0
            shellRoot.boardWheel(horizontal ? -d.y/3 : -d.x/3,horizontal ? 0 : -d.y/3)
            event.accepted=true
        }
    }
    Item {
        id: pageContent
        x: shellRoot.pageShiftX; y: shellRoot.pageShiftY
        width: board.width; height: board.height
        Repeater {
            model: shellRoot.widgets
            delegate: ElementHost {
                id: tile
                required property var modelData
                element: modelData
                meta: shellRoot.meta(modelData.type)
                services: board.services
                theme: board.theme
                renderScale: shellRoot.uiScale
                reduceMotion: board.reduceMotion
                glassMode: board.glassMode
                selected: shellRoot.selectedId === element.id
                editing: shellRoot.editing
                inViewport: !shellRoot.infiniteHome || shellRoot.dragId === element.id ||
                    (shellRoot.resizing && shellRoot.selectedId === element.id) ||
                    (element.x+element.w >= shellRoot.homePanX-2 && element.y+element.h >= shellRoot.homePanY-2 &&
                     element.x <= shellRoot.homePanX+shellRoot.viewColumns+2 && element.y <= shellRoot.homePanY+shellRoot.viewRows+2)
                visible: inViewport
                x: (element.x-shellRoot.homePanX)*(shellRoot.cellW+shellRoot.gap)
                y: (element.y-shellRoot.homePanY)*(shellRoot.cellH+shellRoot.gap)
                width: element.w*shellRoot.cellW+(element.w-1)*shellRoot.gap
                height: element.h*shellRoot.cellH+(element.h-1)*shellRoot.gap
                Behavior on x { enabled: shellRoot.editing && !shellRoot.infiniteHome && !board.reduceMotion; NumberAnimation { duration: board.theme.tokens.motion.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: board.theme.tokens.motion.spatial } }
                Behavior on y { enabled: shellRoot.editing && !shellRoot.infiniteHome && !board.reduceMotion; NumberAnimation { duration: board.theme.tokens.motion.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: board.theme.tokens.motion.spatial } }
                onSelectedRequested: function(id) { shellRoot.selectedId = id }
                onActivated: function(action,payload) {
                    shellRoot.selectedId = tile.element.id
                    shellRoot.openAction(action,payload)
                }
                onDragBegan: function(id,x,y,ox,oy) { shellRoot.beginDrag(id,x,y,ox,oy) }
                onDragMoved: function(x,y) { shellRoot.updateDrag(x,y) }
                onDragEnded: function(cancelled) { shellRoot.endDrag(cancelled) }
                onSettingsRequested: function(id) {
                    board.settingsRequested(id)
                }
                onResizeBegan: function(id) { shellRoot.startResize(id) }
                onResizeMoved: function(x,y) { shellRoot.updateResize(x,y) }
                onResizeEnded: function(cancelled) { shellRoot.finishResize(cancelled) }
                onSwiped: function(dx,dy) { shellRoot.boardSwipe(dx,dy) }
                onSwipeStarted: { shellRoot.swipeX=0; shellRoot.swipeY=0 }
            }
        }
        Rectangle {
            visible: (shellRoot.dragId !== "" && shellRoot.previewValid) || shellRoot.resizing
            property var dragged: shellRoot.widget(shellRoot.dragId)
            property var sizing: shellRoot.resizing ? shellRoot.widget(shellRoot.selectedId) : null
            x: ((sizing ? sizing.x : shellRoot.previewX)-shellRoot.homePanX)*(shellRoot.cellW+shellRoot.gap)
            y: ((sizing ? sizing.y : shellRoot.previewY)-shellRoot.homePanY)*(shellRoot.cellH+shellRoot.gap)
            width: sizing ? shellRoot.resizeW*shellRoot.cellW+(shellRoot.resizeW-1)*shellRoot.gap : dragged ? dragged.w*shellRoot.cellW+(dragged.w-1)*shellRoot.gap : 0
            height: sizing ? shellRoot.resizeH*shellRoot.cellH+(shellRoot.resizeH-1)*shellRoot.gap : dragged ? dragged.h*shellRoot.cellH+(dragged.h-1)*shellRoot.gap : 0
            radius: 24; color: Qt.alpha(board.theme.colors.primary,0.15); border.color: board.theme.colors.primary; border.width: 3
            z: 5
            Behavior on x { enabled: !board.reduceMotion; NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: !board.reduceMotion; NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
            Behavior on width { enabled: !board.reduceMotion; NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
            Behavior on height { enabled: !board.reduceMotion; NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../../Motion" as Physics

Item {
    id: board
    required property var shellRoot
    required property var services
    required property var theme
    property bool reduceMotion: false
    property bool glassMode: false
    property Item xrayBackdrop
    property Item surfaceBackdrop
    property var frameSettings: ({})
    signal settingsRequested(string id)
    function debugTargetRect(target) {
        const r = focusIndicator.targetRect
        const p = board.mapToItem(target,r.x,r.y)
        return Qt.rect(p.x,p.y,r.width,r.height)
    }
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
                xrayBackdrop: board.xrayBackdrop
                surfaceBackdrop: board.surfaceBackdrop
                frameSettings: board.frameSettings
                selected: shellRoot.selectedId === element.id
                externalFocus: true
                editing: shellRoot.editing
                inViewport: !shellRoot.infiniteHome || shellRoot.dragId === element.id ||
                    (shellRoot.resizing && shellRoot.selectedId === element.id) ||
                    (element.x+element.w >= shellRoot.homePanX-2 && element.y+element.h >= shellRoot.homePanY-2 &&
                     element.x <= shellRoot.homePanX+shellRoot.viewColumns+2 && element.y <= shellRoot.homePanY+shellRoot.viewRows+2)
                visible: inViewport
                readonly property real targetX: (element.x-shellRoot.homePanX)*(shellRoot.cellW+shellRoot.gap)
                readonly property real targetY: (element.y-shellRoot.homePanY)*(shellRoot.cellH+shellRoot.gap)
                property bool positionReady: false
                function syncPosition() {
                    if (positionReady && shellRoot.editing && !shellRoot.infiniteHome && !board.reduceMotion) {
                        positionX.retarget(targetX)
                        positionY.retarget(targetY)
                    } else {
                        positionX.snapTo(targetX)
                        positionY.snapTo(targetY)
                    }
                }
                onTargetXChanged: syncPosition()
                onTargetYChanged: syncPosition()
                Component.onCompleted: { positionReady=true; positionX.snapTo(targetX); positionY.snapTo(targetY) }
                x: positionX.value
                y: positionY.value
                Physics.SpatialSpring { id: positionX; reduceMotion: board.reduceMotion }
                Physics.SpatialSpring { id: positionY; reduceMotion: board.reduceMotion }
                width: element.w*shellRoot.cellW+(element.w-1)*shellRoot.gap
                height: element.h*shellRoot.cellH+(element.h-1)*shellRoot.gap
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
        MovingFocus {
            id: focusIndicator
            readonly property var selectedElement: shellRoot.widget(shellRoot.selectedId)
            readonly property real cellWidth: shellRoot.cellW+shellRoot.gap
            readonly property real cellHeight: shellRoot.cellH+shellRoot.gap
            readonly property real tileWidth: selectedElement ? selectedElement.w*cellWidth-shellRoot.gap : 0
            readonly property real tileHeight: selectedElement ? selectedElement.h*cellHeight-shellRoot.gap : 0
            readonly property bool square: !!selectedElement && selectedElement.type === "game" && selectedElement.w <= selectedElement.h
            targetRect: selectedElement ? Qt.rect(
                (selectedElement.x-shellRoot.homePanX)*cellWidth+(square ? (tileWidth-Math.min(tileWidth,tileHeight))/2 : 0),
                (selectedElement.y-shellRoot.homePanY)*cellHeight+(square ? (tileHeight-Math.min(tileWidth,tileHeight))/2 : 0),
                square ? Math.min(tileWidth,tileHeight) : tileWidth,
                square ? Math.min(tileWidth,tileHeight) : tileHeight) : Qt.rect(0,0,0,0)
            active: !!selectedElement && !shellRoot.editing && shellRoot.inputMode !== "touch"
            tint: selectedElement && selectedElement.type === "library" ? board.theme.featureText : board.theme.colors.primary
            reduceMotion: board.reduceMotion
            z: 4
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

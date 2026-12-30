pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "../Services/SurfaceColors.js" as Surfaces

Item {
    id: host
    required property var element
    required property var meta
    required property var services
    required property var theme
    required property bool selected
    required property bool editing
    property real renderScale: 1
    property bool reduceMotion: false
    property bool glassMode: false
    property Item xrayBackdrop
    property Item surfaceBackdrop
    property var frameSettings: ({})
    property bool inViewport: true
    property bool externalFocus: false
    signal selectedRequested(string id)
    signal activated(string action, var payload)
    signal dragBegan(string id, real x, real y, real ox, real oy)
    signal dragMoved(real x, real y)
    signal dragEnded(bool cancelled)
    signal settingsRequested(string id)
    signal resizeBegan(string id)
    signal resizeMoved(real x, real y)
    signal resizeEnded(bool cancelled)
    signal swiped(real dx, real dy)
    signal swipeStarted()

    readonly property var loadedContent: content.item
    readonly property int currentPage: loadedContent ? Number(loadedContent.pageIndex || 0) : -1
    readonly property var style: element.style || ({})
    readonly property var material: Surfaces.elementMaterial(frameSettings,element)
    readonly property real corner: Math.max(8,Math.min(40,Number(style.radius) || 26))
    readonly property bool squareGame: element.type === "game" && Number(element.w || 1) <= Number(element.h || 1)
    readonly property real squareSize: Math.min(width,height)
    readonly property color baseColor: Surfaces.element(theme,frameSettings,element)
    SurfaceCard {
        anchors.centerIn: parent
        width: host.squareGame ? host.squareSize : host.width
        height: host.squareGame ? host.squareSize : host.height
        cornerRadius: host.corner
        theme: host.theme
        settings: host.frameSettings
        element: host.element
        xrayBackdrop: host.xrayBackdrop
        surfaceBackdrop: host.surfaceBackdrop
    }
    Item {
        anchors.fill: parent
        clip: true
        Loader {
            id: content
            anchors.fill: parent
            active: host.inViewport
        }
    }
    property bool initialized: false
    function loadContent() {
        if (!initialized || !meta) return
        content.setSource("file://"+Quickshell.shellDir.split("/").map(encodeURIComponent).join("/")+"/"+meta.source, {
            element: Qt.binding(function() { return host.element }),
            services: Qt.binding(function() { return host.services }),
            theme: Qt.binding(function() { return host.theme }),
            frameSettings: Qt.binding(function() { return host.frameSettings }),
            renderScale: Qt.binding(function() { return host.renderScale })
        })
    }
    onMetaChanged: loadContent()
    Component.onCompleted: { initialized = true; loadContent() }
    Rectangle {
        anchors.centerIn: parent
        width: host.squareGame ? host.squareSize : host.width
        height: host.squareGame ? host.squareSize : host.height
        radius: host.corner
        color: "transparent"
        border.width: host.selected && host.editing ? 3 : 0
        border.color: host.element.type === "library" ? host.theme.featureText : host.theme.colors.primary
        z: 2
    }
    FocusCorners {
        anchors.centerIn: parent
        width: host.squareGame ? host.squareSize : host.width
        height: host.squareGame ? host.squareSize : host.height
        z: 3
        active: host.selected && !host.editing && !host.externalFocus
        color: host.element.type === "library" ? host.theme.featureText : host.theme.colors.primary
        reduceMotion: host.reduceMotion
        inset: 3
        armLength: 30
        cornerRadius: host.corner
        strokeWidth: 3
    }
    HoverHandler {
        enabled: !host.editing && host.element.type === "game"
        acceptedDevices: PointerDevice.Mouse
        onHoveredChanged: if (hovered) host.selectedRequested(host.element.id)
    }
    Connections {
        target: content.item
        ignoreUnknownSignals: true
        function onActionRequested(action, payload) { host.activated(action,payload) }
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: host.editing || !host.loadedContent || !host.loadedContent.handlesInput
        cursorShape: host.editing ? Qt.OpenHandCursor : Qt.PointingHandCursor
        property real startX: 0
        property real startY: 0
        property bool dragging: false
        property bool held: false
        property bool swiping: false
        property real lastX: 0
        property real lastY: 0
        property real swipeStartX: 0
        property real swipeStartY: 0
        onPressed: function(mouse) {
            startX=mouse.x; startY=mouse.y; lastX=mouse.x; lastY=mouse.y
            dragging=false; held=false; swiping=false
            if (!host.editing) {
                const p=mapToItem(host.parent,mouse.x,mouse.y)
                swipeStartX=p.x; swipeStartY=p.y; lastX=p.x; lastY=p.y
                host.swipeStarted()
            }
            host.selectedRequested(host.element.id)
            if (host.editing) {
                const p=host.mapToItem(host.parent,mouse.x,mouse.y)
                host.dragBegan(host.element.id,p.x,p.y,mouse.x,mouse.y)
            }
        }
        onPositionChanged: function(mouse) {
            if (!pressed) return
            if (!host.editing) {
                const p=mapToItem(host.parent,mouse.x,mouse.y)
                if (Math.abs(p.x-swipeStartX)+Math.abs(p.y-swipeStartY)>30) swiping=true
                if (swiping) {
                    host.swiped(p.x-lastX,p.y-lastY)
                    lastX=p.x; lastY=p.y
                }
                return
            }
            if (Math.abs(mouse.x-startX)+Math.abs(mouse.y-startY)>7) dragging=true
            if (dragging) {
                const p=host.mapToItem(host.parent,mouse.x,mouse.y)
                host.dragMoved(p.x,p.y)
            }
        }
        onReleased: if (host.editing) host.dragEnded(false)
        onCanceled: if (host.editing) host.dragEnded(true)
        onPressAndHold: if (!host.editing) { held=true; host.selectedRequested(host.element.id) }
        onClicked: if (!host.editing && !held && !swiping) host.activated((host.element.options && host.element.options.action) || host.meta.action || "",host.element.options || ({}))
    }
    Rectangle {
        visible: host.editing && host.selected && host.width >= 48 && host.height >= 48
        z: 3
        anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 6
        width: Math.min(36,host.width-12); height: Math.min(36,host.height-12); radius: width/2
        color: host.theme.colors.primary_container
        Glyph {
            anchors.centerIn: parent
            name: "settings"; tint: host.theme.colors.on_primary_container
            width: 20; height: 20
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: host.settingsRequested(host.element.id)
        }
    }
    Rectangle {
        visible: host.editing && host.selected && host.width >= 48 && host.height >= 84
        z: 3
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 6
        width: Math.min(36,host.width-12); height: Math.min(36,host.height-12); radius: width/2
        color: host.theme.colors.primary_container
        Glyph {
            anchors.centerIn: parent
            name: "expand"; tint: host.theme.colors.on_primary_container
            width: 20; height: 20
            rotation: 135
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.SizeFDiagCursor
            onPressed: host.resizeBegan(host.element.id)
            onPositionChanged: function(mouse) {
                if (pressed) {
                    const p=mapToItem(host.parent,mouse.x,mouse.y)
                    host.resizeMoved(p.x,p.y)
                }
            }
            onReleased: host.resizeEnded(false)
            onCanceled: host.resizeEnded(true)
        }
    }
}

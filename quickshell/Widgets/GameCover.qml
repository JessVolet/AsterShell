pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Window

// Crop uniformly to the tile. Only artwork is masked.
Item {
    id: cover
    clip: true
    property url source
    property real radius: 20
    property bool contain: false
    property bool parallaxEnabled: false
    property real parallax: 0
    readonly property real overscan: parallaxEnabled && !contain ? 0.06 : 0
    readonly property bool ready: art.status === Image.Ready || softwareArt.status === Image.Ready
    // The shell can scale the scene. Render the mask and artwork at the
    // destination resolution before the rounded texture is composited.
    readonly property real rasterScale: Math.max(1, Screen.devicePixelRatio) *
        Math.max(1, cover.mapToItem(null, 0, 0, 1, 1).width)
    readonly property size textureResolution: Qt.size(
        Math.max(1, Math.ceil(width * rasterScale)),
        Math.max(1, Math.ceil(height * rasterScale)))
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: cover.radius
        color: "white"
        antialiasing: true
        visible: false
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: cover.textureResolution
    }
    Item {
        anchors.fill: parent
        visible: GraphicsInfo.api !== GraphicsInfo.Software
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
        layer.smooth: true
        layer.textureSize: cover.textureResolution
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask }
        Image {
            id: art
            x: -parent.width*cover.overscan/2 + Math.max(-1,Math.min(1,cover.parallax))*parent.width*cover.overscan/2
            y: -parent.height*cover.overscan/2
            width: parent.width*(1+cover.overscan); height: parent.height*(1+cover.overscan)
            source: cover.source
            fillMode: cover.contain ? Image.PreserveAspectFit : Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            asynchronous: true
            clip: true
        }
    }
    Image {
        id: softwareArt
        x: -parent.width*cover.overscan/2 + Math.max(-1,Math.min(1,cover.parallax))*parent.width*cover.overscan/2
        y: -parent.height*cover.overscan/2
        width: parent.width*(1+cover.overscan); height: parent.height*(1+cover.overscan)
        visible: GraphicsInfo.api === GraphicsInfo.Software
        source: cover.source
        fillMode: cover.contain ? Image.PreserveAspectFit : Image.PreserveAspectCrop
        smooth: true
        mipmap: true
        asynchronous: true
        clip: true
    }
}

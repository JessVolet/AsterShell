pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects

// Crop uniformly to the tile. Only artwork is masked.
Item {
    id: cover
    property url source
    property real radius: 20
    property bool contain: false
    readonly property bool ready: art.status === Image.Ready
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: cover.radius
        color: "white"
        visible: false
        layer.enabled: true
    }
    Item {
        anchors.fill: parent
        visible: GraphicsInfo.api !== GraphicsInfo.Software
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask }
        Image {
            id: art
            anchors.fill: parent
            source: cover.source
            fillMode: cover.contain ? Image.PreserveAspectFit : Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            asynchronous: true
            clip: true
        }
    }
    Image {
        anchors.fill: parent
        visible: GraphicsInfo.api === GraphicsInfo.Software
        source: cover.source
        fillMode: cover.contain ? Image.PreserveAspectFit : Image.PreserveAspectCrop
        smooth: true
        mipmap: true
        asynchronous: true
        clip: true
    }
}

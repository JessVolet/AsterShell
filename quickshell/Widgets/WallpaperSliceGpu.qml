pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects

// Render the wallpaper in scene coordinates before applying blur and the
// tile mask. No shell controls or card surfaces enter the source texture.
Item {
    id: slice
    required property var sourceLayer
    required property Item tile
    property real cornerRadius: 0
    property int blurRadius: 0
    readonly property rect sampleRect: tile && sourceLayer
        ? tile.mapToItem(sourceLayer, 0, 0, tile.width, tile.height)
        : Qt.rect(0, 0, 0, 0)
    // Include neighboring pixels so the blur does not darken tile edges.
    readonly property real padding: blurRadius > 0 ? Math.ceil(blurRadius * 2) : 0

    Item {
        id: padded
        anchors.fill: parent
        anchors.margins: -slice.padding
        Item {
            id: art
            anchors.fill: parent
            visible: false
            layer.enabled: true
            Rectangle {
                anchors.fill: parent
                color: slice.sourceLayer ? slice.sourceLayer.baseColor : "transparent"
            }
            Item {
                anchors.fill: parent
                opacity: slice.sourceLayer ? slice.sourceLayer.imageOpacity : 1
                Image {
                    x: slice.padding - slice.sampleRect.x
                    y: slice.padding - slice.sampleRect.y
                    width: slice.sourceLayer ? slice.sourceLayer.width : 0
                    height: slice.sourceLayer ? slice.sourceLayer.height : 0
                    source: slice.sourceLayer ? slice.sourceLayer.baseDisplayUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                }
                Image {
                    x: slice.padding - slice.sampleRect.x
                    y: slice.padding - slice.sampleRect.y
                    width: slice.sourceLayer ? slice.sourceLayer.width : 0
                    height: slice.sourceLayer ? slice.sourceLayer.height : 0
                    source: slice.sourceLayer ? slice.sourceLayer.focusDisplayUrl : ""
                    fillMode: slice.sourceLayer && slice.sourceLayer.containFocus
                        ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                    opacity: slice.sourceLayer ? slice.sourceLayer.focusAmount : 0
                    asynchronous: true
                    smooth: true
                }
            }
        }
        Item {
            id: maskScene
            anchors.fill: parent
            visible: false
            layer.enabled: true
            Rectangle {
                anchors.centerIn: parent
                width: slice.width
                height: slice.height
                radius: slice.cornerRadius
                color: "white"
                antialiasing: true
            }
        }
        MultiEffect {
            anchors.fill: parent
            source: art
            blurEnabled: slice.blurRadius > 0
            blurMax: Math.max(2, slice.blurRadius)
            blur: 1
            autoPaddingEnabled: false
            maskEnabled: true
            maskSource: maskScene
        }
    }
}

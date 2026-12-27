pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

// Cover art is rotated as a group. Each cover keeps its original aspect ratio.
Item {
    id: mosaic
    required property var covers
    required property color surfaceColor
    required property Item cardMask
    readonly property bool hardwareMask: GraphicsInfo.api !== GraphicsInfo.Software
    layer.enabled: hardwareMask
    layer.effect: MultiEffect { maskEnabled: true; maskSource: mosaic.cardMask }
    readonly property int count: Math.min(36,covers.length)
    readonly property real inset: 0
    readonly property real leftEdge: width*0.48
    readonly property real artWidth: Math.max(1,width-leftEdge-inset)
    readonly property real artHeight: Math.max(1,height-2*inset)
    readonly property int columns: Math.max(1,Math.min(7,
        Math.ceil(Math.sqrt(count*artWidth/artHeight/0.70))))
    readonly property int rows: Math.max(1,Math.ceil(count/columns))
    readonly property real tileWidth: 64
    readonly property real tileHeight: tileWidth*1.42
    // Cover the entire viewport after rotation, including its corners.
    readonly property real angle: 13*Math.PI/180
    readonly property real fit: Math.max(
        (artWidth*Math.cos(angle)+artHeight*Math.sin(angle))/(columns*tileWidth),
        (artWidth*Math.sin(angle)+artHeight*Math.cos(angle))/(rows*tileHeight))

    Item {
        id: window
        x: mosaic.leftEdge; y: mosaic.inset
        width: mosaic.artWidth; height: mosaic.artHeight
        clip: true
        Item {
            id: grid
            width: mosaic.columns*mosaic.tileWidth
            height: mosaic.rows*mosaic.tileHeight
            anchors.centerIn: parent
            scale: mosaic.fit
            rotation: -13
            Repeater {
                model: mosaic.count ? mosaic.columns*mosaic.rows : 0
                delegate: Rectangle {
                    id: cover
                    required property int index
                    x: (index%mosaic.columns)*mosaic.tileWidth
                    y: Math.floor(index/mosaic.columns)*mosaic.tileHeight
                    width: mosaic.tileWidth; height: mosaic.tileHeight
                    color: mosaic.surfaceColor
                    Image {
                        anchors.fill: parent
                        source: mosaic.count ? mosaic.covers[cover.index%mosaic.count] : ""
                        fillMode: Image.PreserveAspectCrop
                        clip: true
                        asynchronous: true
                        smooth: true
                        cache: true
                    }
                }
            }
        }
        Rectangle {
            x: 0; y: 0; width: 2; height: parent.height
            color: mosaic.surfaceColor
        }
        // Match the card surface along the diagonal leading edge.
        Shape {
            anchors.fill: parent
            ShapePath {
                strokeColor: "transparent"
                fillColor: mosaic.surfaceColor
                startX: 0; startY: 0
                PathLine { x: window.width*0.34; y: 0 }
                PathLine { x: 0; y: window.height }
                PathLine { x: 0; y: 0 }
            }
        }
    }
}

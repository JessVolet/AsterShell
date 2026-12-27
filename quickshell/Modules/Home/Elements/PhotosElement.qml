pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import QtQuick.Effects
import "."
import "../../../Widgets"

ElementContent {
    id: card
    readonly property var sources: Array.isArray(options.sources) ? options.sources : []
    function pageCount() { return Math.max(1,sources.length) }
    readonly property real corner: Math.max(8,Math.min(40,Number(style.radius) || 26))
    readonly property real rasterScale: Math.max(1,renderScale * Screen.devicePixelRatio)
    Rectangle {
        id: photoMask
        anchors.fill: parent
        radius: card.corner
        color: "white"
        visible: false
        layer.enabled: true
        layer.textureSize: Qt.size(Math.ceil(width*card.rasterScale),Math.ceil(height*card.rasterScale))
    }
    Item {
        anchors.fill: parent
        // Only artwork needs the rounded mask. Text and controls stay in the scene.
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
        layer.textureSize: Qt.size(Math.ceil(width*card.rasterScale),Math.ceil(height*card.rasterScale))
        layer.effect: MultiEffect { maskEnabled: true; maskSource: photoMask }
        Image {
            anchors.fill: parent
            source: card.sources.length ? card.sources[card.pageIndex%card.sources.length] : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }
    Glyph {
        visible: !card.sources.length
        anchors.centerIn: parent
        name: "grid"; tint: card.foreground; width: 36; height: 36
    }
    Rectangle {
        visible: card.sources.length > 1
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 10
        width: 60; height: 26; radius: 13; color: card.theme.overlayColors.glass
        Text { anchors.centerIn: parent; text: (card.pageIndex%card.sources.length+1)+" / "+card.sources.length; color: card.theme.overlayColors.text; font.pixelSize: 13 }
    }
}

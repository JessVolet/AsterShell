pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects

// Sample only the background scene. Text and artwork in the tile stay sharp.
Item {
    id: frost
    required property Item backdrop
    required property real cornerRadius
    required property int blurRadius
    property Item tile
    readonly property rect sampleRect: tile && backdrop
        ? tile.mapToItem(backdrop, 0, 0, tile.width, tile.height)
        : Qt.rect(0, 0, 1, 1)

    ShaderEffectSource {
        id: sample
        anchors.fill: parent
        sourceItem: frost.backdrop
        sourceRect: frost.sampleRect
        hideSource: false
        live: true
        visible: false
    }
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: frost.cornerRadius
        color: "white"
        antialiasing: true
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        anchors.fill: parent
        source: sample
        blurEnabled: frost.blurRadius > 0
        blurMax: Math.max(2, frost.blurRadius)
        blur: 1
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: mask
    }
}

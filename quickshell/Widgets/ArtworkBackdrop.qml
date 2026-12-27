pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects

Item {
    id: backdrop
    required property var ink
    property url artUrl
    property url softwareSource
    property real radius: 26
    property real tintOpacity: 0.82
    Rectangle {
        id: mask
        anchors.fill: parent; radius: backdrop.radius
        color: "white"; visible: false; layer.enabled: true
    }
    Item {
        anchors.fill: parent
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask }
        Rectangle { anchors.fill: parent; radius: backdrop.radius; color: backdrop.ink.surface }
        Image {
            id: art
            anchors.fill: parent; source: backdrop.artUrl
            fillMode: Image.PreserveAspectCrop; asynchronous: true
            visible: GraphicsInfo.api !== GraphicsInfo.Software
            layer.enabled: true
        }
        MultiEffect {
            anchors.fill: parent; source: art
            visible: GraphicsInfo.api !== GraphicsInfo.Software && art.status === Image.Ready
            blurEnabled: true; blurMax: 64; blur: 1; autoPaddingEnabled: false
        }
        Image {
            anchors.fill: parent; source: backdrop.softwareSource
            visible: GraphicsInfo.api === GraphicsInfo.Software && source.toString() !== ""
            fillMode: Image.PreserveAspectCrop
            clip: true
        }
        Rectangle {
            anchors.fill: parent; radius: backdrop.radius
            color: Qt.alpha(backdrop.ink.surface,backdrop.tintOpacity)
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects

// Wallpaper pixels and the optional Frame effect are separate sources.
Item {
    id: layerRoot
    required property color baseColor
    property url baseUrl
    property url focusUrl
    property bool focused: false
    property bool containFocus: false
    property bool reduceMotion: false
    property int duration: 250
    property real imageOpacity: 1
    property int blurRadius: 0
    readonly property bool baseReady: art.baseReady
    readonly property bool focusReady: art.focusReady
    readonly property bool imageReady: baseReady || focusAmount > 0
    readonly property url baseDisplayUrl: art.baseDisplayUrl
    readonly property url focusDisplayUrl: art.focusDisplayUrl
    readonly property real focusAmount: art.focusAmount
    readonly property Item rawSource: rawScene

    Item {
        id: rawScene
        anchors.fill: parent
        Rectangle {
            anchors.fill: parent
            color: layerRoot.baseColor
        }
        Item {
            anchors.fill: parent
            opacity: Math.max(0, Math.min(1, layerRoot.imageOpacity))
            FocusWallpaper {
                id: art
                anchors.fill: parent
                baseUrl: layerRoot.baseUrl
                focusUrl: layerRoot.focusUrl
                focused: layerRoot.focused
                containFocus: layerRoot.containFocus
                reduceMotion: layerRoot.reduceMotion
                duration: layerRoot.duration
            }
        }
    }
    // Xray consumers sample rawSource, bypassing this Frame blur.
    MultiEffect {
        anchors.fill: parent
        source: rawScene
        visible: GraphicsInfo.api !== GraphicsInfo.Software && layerRoot.blurRadius > 0
        blurEnabled: true
        blurMax: Math.max(2, layerRoot.blurRadius)
        blur: 1
        autoPaddingEnabled: false
    }
}

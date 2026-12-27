import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

Item {
    id: glass
    required property string pathData
    required property color tint
    property Item backdrop
    property int blurRadius: 32
    property bool blurActive: false
    Shape {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: glass.blurActive
        ShapePath {
            strokeColor: "transparent"; fillColor: "white"
            PathSvg { path: glass.pathData }
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: glass.backdrop
        visible: glass.blurActive && !!glass.backdrop && GraphicsInfo.api !== GraphicsInfo.Software
        blurEnabled: glass.blurRadius > 0
        blurMax: Math.max(1,glass.blurRadius)
        blur: 1
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: mask
    }
    Shape {
        anchors.fill: parent
        ShapePath {
            strokeColor: "transparent"
            fillColor: glass.tint
            PathSvg { path: glass.pathData }
        }
    }
}

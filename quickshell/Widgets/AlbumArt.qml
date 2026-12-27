pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

Item {
    id: art
    required property var ink
    property url source
    property url softwareSource
    property int lobes: 12
    function contour() {
        const size=Math.min(width,height), center=size/2, points=[]
        for (let i=0;i<240;i++) {
            const a=2*Math.PI*i/240
            const r=size*(0.465+0.025*Math.cos(lobes*a))
            points.push([center+r*Math.cos(a),center+r*Math.sin(a)])
        }
        let path="M "+points[0][0]+" "+points[0][1]
        for (let i=0;i<points.length;i++) {
            const a=points[(i+points.length-1)%points.length], b=points[i]
            const c=points[(i+1)%points.length], d=points[(i+2)%points.length]
            path+=" C "+(b[0]+(c[0]-a[0])/6)+" "+(b[1]+(c[1]-a[1])/6)
                +" "+(c[0]-(d[0]-b[0])/6)+" "+(c[1]-(d[1]-b[1])/6)+" "+c[0]+" "+c[1]
        }
        return path+" Z"
    }
    Shape {
        id: mask
        anchors.fill: parent; visible: false; layer.enabled: true
        ShapePath {
            strokeColor: "transparent"; fillColor: "white"
            PathSvg { path: art.contour() }
        }
    }
    Item {
        anchors.fill: parent
        visible: GraphicsInfo.api !== GraphicsInfo.Software
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask }
        Rectangle { anchors.fill: parent; radius: width/2; color: art.ink.raised }
        Image {
            anchors.fill: parent; source: art.source
            fillMode: Image.PreserveAspectCrop; asynchronous: true
        }
    }
    Image {
        anchors.fill: parent
        visible: GraphicsInfo.api === GraphicsInfo.Software && art.softwareSource.toString() !== ""
        source: art.softwareSource; fillMode: Image.PreserveAspectFit
    }
    Rectangle {
        anchors.fill: parent; radius: width/2; color: art.ink.raised
        visible: GraphicsInfo.api === GraphicsInfo.Software && art.softwareSource.toString() === ""
        Image { anchors.fill: parent; source: art.source; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
    }
}

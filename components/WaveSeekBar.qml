pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes

Item {
    id: bar
    required property var ink
    property real position: 0
    property real duration: 0
    property bool available: false
    property bool dragging: false
    property real dragValue: 0
    readonly property real fraction: Math.max(0,Math.min(1,dragging ? dragValue : duration > 0 ? position/duration : 0))
    signal seekRequested(real seconds)
    implicitHeight: 42
    activeFocusOnTab: available
    Accessible.name: "Posición de reproducción"; Accessible.role: Accessible.Slider
    function wave() {
        const end=Math.max(0,(width-16)*fraction), y=10
        let path="M 0 "+y
        for (let x=2;x<end;x+=2) path+=" L "+x+" "+(y+2.5*Math.sin(x*Math.PI/9))
        return path+" L "+end+" "+y
    }
    function at(x) { return Math.max(0,Math.min(1,(x-8)/Math.max(1,width-16))) }
    function stamp(seconds) {
        const n=Math.max(0,Math.floor(seconds || 0))
        return Math.floor(n/60)+":"+("0"+n%60).slice(-2)
    }
    Item {
        x: 8; y: 0; width: parent.width-16; height: 20
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 4; radius: 2; color: bar.ink.outline
        }
        Shape {
            anchors.fill: parent
            ShapePath {
                strokeColor: bar.ink.accent; strokeWidth: 3
                fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathSvg { path: bar.wave() }
            }
        }
        Rectangle {
            x: parent.width*bar.fraction-7; y: 3
            width: 14; height: 14; radius: 7; color: bar.ink.accent
            border.width: bar.activeFocus ? 2 : 0; border.color: bar.ink.onAccent
        }
    }
    Text {
        x: 4; y: 23; text: bar.stamp(bar.dragging ? bar.dragValue*bar.duration : bar.position)
        color: bar.ink.secondary; font.pixelSize: 12
    }
    Text {
        anchors.right: parent.right; anchors.rightMargin: 4; y: 23
        text: bar.duration > 0 ? bar.stamp(bar.duration) : "—"
        color: bar.ink.secondary; font.pixelSize: 12
    }
    MouseArea {
        anchors.fill: parent; enabled: bar.available
        onPressed: function(mouse) { bar.forceActiveFocus(); bar.dragValue=bar.at(mouse.x); bar.dragging=true }
        onPositionChanged: function(mouse) { if (pressed) bar.dragValue=bar.at(mouse.x) }
        onReleased: { bar.seekRequested(bar.dragValue*bar.duration); bar.dragging=false }
        onCanceled: bar.dragging=false
    }
    Keys.onPressed: function(event) {
        if (!available || (event.key !== Qt.Key_Left && event.key !== Qt.Key_Right)) return
        seekRequested(Math.max(0,Math.min(duration,position+(event.key === Qt.Key_Left ? -5 : 5))))
        event.accepted=true
    }
}

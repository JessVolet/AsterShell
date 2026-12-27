import QtQuick
import QtQuick.Shapes

// The status pill and quick settings share a single contour.
Item {
    id: surface
    required property var ink
    required property real progress
    property real rightMargin: 96
    readonly property real p: Math.max(0,Math.min(1,progress))
    function outline() {
        const k=0.55228475, r=28, n=16*p
        const right=width-surface.rightMargin, tab=right-310, left=tab+(right-370-tab)*p
        const shoulder=52+28*p, bottom=80+282*p
        function l(x,y) { return " L "+x+" "+y }
        function c(a,b,d,e,x,y) { return " C "+a+" "+b+" "+d+" "+e+" "+x+" "+y }
        return "M "+(tab+r)+" 24"+l(right-r,24)
            +c(right-r+r*k,24,right,52-r*k,right,52)
            +l(right,bottom-r)+c(right,bottom-r+r*k,right-r+r*k,bottom,right-r,bottom)
            +l(left+r,bottom)+c(left+r-r*k,bottom,left,bottom-r+r*k,left,bottom-r)
            +l(left,shoulder+n)
            +c(left,shoulder+n-n*k,left+n-n*k,shoulder,left+n,shoulder)
            +l(tab-n,shoulder)
            +c(tab-n+n*k,shoulder,tab,shoulder-n+n*k,tab,shoulder-n)
            +l(tab,52)+c(tab,52-r*k,tab+r-r*k,24,tab+r,24)+" Z"
    }
    Shape {
        visible: surface.p > 0.001
        anchors.fill: parent
        ShapePath {
            strokeColor: surface.ink.outline
            strokeWidth: 1
            fillColor: surface.ink.glass
            PathSvg { path: surface.outline() }
        }
    }
}

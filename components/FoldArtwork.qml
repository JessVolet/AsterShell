import QtQuick
import QtQuick.Shapes

// Folded surfaces follow the current Material palette.
Item {
    id: art
    required property var theme
    readonly property color base: theme.featureSurface
    readonly property color lit: Qt.tint(base,Qt.alpha(theme.featureText,0.36))
    readonly property color shadow: Qt.tint(base,Qt.alpha(theme.colors.scrim,0.32))
    readonly property color edge: Qt.tint(base,Qt.alpha(theme.colors.scrim,0.54))
    component Face: ShapePath {
        id: face
        required property color fromColor
        required property color toColor
        required property var vertices
        strokeColor: "transparent"
        fillGradient: LinearGradient {
            x1: 40; y1: 0; x2: 310; y2: 300
            GradientStop { position: 0; color: face.fromColor }
            GradientStop { position: 1; color: face.toColor }
        }
        PathPolyline { path: face.vertices }
    }
    Item {
        id: foldGeometry
        width: 330; height: 310
        readonly property real fitScale: Math.min(art.width/330, art.height/310)
        x: art.width-width*fitScale
        y: (art.height-height*fitScale)/2
        transform: Scale { xScale: foldGeometry.fitScale; yScale: foldGeometry.fitScale }
        Shape {
            anchors.fill: parent
            Face { fromColor: art.shadow; toColor: art.edge; vertices: [Qt.point(12,279),Qt.point(102,204),Qt.point(320,190),Qt.point(330,270),Qt.point(186,294),Qt.point(12,279)] }
            Face { fromColor: art.lit; toColor: art.base; vertices: [Qt.point(12,279),Qt.point(68,222),Qt.point(232,175),Qt.point(330,203),Qt.point(184,281),Qt.point(12,279)] }
            Face { fromColor: art.shadow; toColor: art.edge; vertices: [Qt.point(68,222),Qt.point(98,151),Qt.point(330,110),Qt.point(232,175),Qt.point(68,222)] }
            Face { fromColor: art.lit; toColor: art.base; vertices: [Qt.point(98,151),Qt.point(330,110),Qt.point(227,190),Qt.point(68,222),Qt.point(98,151)] }
            Face { fromColor: art.base; toColor: art.shadow; vertices: [Qt.point(98,151),Qt.point(70,62),Qt.point(330,14),Qt.point(245,105),Qt.point(98,151)] }
            Face { fromColor: art.shadow; toColor: art.edge; vertices: [Qt.point(70,62),Qt.point(245,105),Qt.point(98,151),Qt.point(70,62)] }
            Face { fromColor: art.lit; toColor: art.base; vertices: [Qt.point(98,151),Qt.point(175,65),Qt.point(285,0),Qt.point(330,0),Qt.point(330,110),Qt.point(98,151)] }
        }
    }
}

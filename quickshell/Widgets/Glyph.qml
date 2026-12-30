pragma ComponentBehavior: Bound
import QtQuick
import "../Services/Icons/IconRegistry.js" as Icons

// Names can be semantic roles, Material names or existing shell names.
Item {
    id: icon
    required property string name
    required property color tint
    property real iconSize: Math.min(width, height)
    property bool decorative: true
    property string pack: "material"
    property string style: "round"
    readonly property bool alternate: pack === "material" &&
        (style === "filled" || style === "outlined" || style === "sharp")
    Accessible.ignored: decorative

    GlyphShape {
        anchors.fill: parent
        visible: !icon.alternate
        paths: icon.alternate ? [] : Icons.resolve(icon.name, icon.pack)
        tint: icon.tint
        iconSize: icon.iconSize
    }
    Loader {
        anchors.fill: parent
        active: icon.alternate
        sourceComponent: Component {
            MaterialVariantGlyph {
                name: icon.name
                style: icon.style
                tint: icon.tint
                iconSize: icon.iconSize
            }
        }
    }
}

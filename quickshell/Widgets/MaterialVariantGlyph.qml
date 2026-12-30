pragma ComponentBehavior: Bound
import QtQuick
import "../Services/Icons/MaterialVariants.js" as Variants

GlyphShape {
    id: glyph
    required property string name
    required property string style
    paths: Variants.resolve(name, style)
}

pragma ComponentBehavior: Bound
import QtQuick
import "../Services/FooterHints.js" as Hints

// The visible row is also the docking target for the Frame contour.
Item {
    id: footer
    required property var theme
    property var hints: []
    property real maxWidth: 800
    property bool compact: false
    property bool reduceMotion: false
    readonly property int fontSize: compact ? 14 : 16
    readonly property int gap: compact ? 12 : 16
    FontMetrics {
        id: metrics
        font.pixelSize: footer.fontSize
    }
    readonly property var fitted: Hints.fit(hints,maxWidth,function(text,bold) {
        return metrics.advanceWidth(text)+(bold && text.length ? 2 : 0)
    },gap)
    implicitWidth: content.implicitWidth
    implicitHeight: content.implicitHeight
    Row {
        id: content
        spacing: footer.gap
        Repeater {
            model: footer.fitted
            delegate: Row {
                id: hint
                required property var modelData
                spacing: 5
                opacity: 0
                Component.onCompleted: opacity=1
                Behavior on opacity {
                    enabled: !footer.reduceMotion
                    NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                }
                Text {
                    visible: !!hint.modelData.key
                    text: hint.modelData.key
                    color: footer.theme.colors.primary
                    font.pixelSize: footer.fontSize
                    font.weight: Font.DemiBold
                }
                Text {
                    visible: !!hint.modelData.label
                    text: hint.modelData.label
                    color: footer.theme.colors.on_surface_variant
                    font.pixelSize: footer.fontSize
                }
            }
        }
    }
}

import QtQuick
import qs.DCommon.Common

Rectangle {
    anchors.fill: parent
    // Keep the ring within the control's bounds inside clipped scroll views.
    anchors.margins: Style.focusRingWidth
    radius: Math.min(Style.fullRadius(width, height),
        Math.max(0, (parent && typeof parent.radius === "number" ? parent.radius : Style.fullRadius(width, height)) - Style.focusRingWidth))
    color: "transparent"
    border.width: Style.focusRingWidth
    border.color: Style.focusRingColor
    visible: parent.activeFocus
}

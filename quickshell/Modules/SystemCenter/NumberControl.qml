import QtQuick
import "../../Widgets"

Row {
    id: control
    required property var theme
    required property string label
    required property int value
    property int minimum: 1
    property int maximum: 20
    property int step: 1
    signal valueRequested(int value)
    spacing: 10
    Text {
        width: 110; height: 44
        text: control.label; color: control.theme.colors.on_surface
        font.pixelSize: 17; verticalAlignment: Text.AlignVCenter
    }
    ActionChip {
        theme: control.theme; label: "−"; opacity: control.value > control.minimum ? 1 : 0.4
        enabled: control.value > control.minimum
        onTriggered: control.valueRequested(Math.max(control.minimum,control.value-control.step))
    }
    Text {
        width: 30; height: 44; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        text: control.value; color: control.theme.colors.on_surface; font.pixelSize: 19
    }
    ActionChip {
        theme: control.theme; label: "+"; opacity: control.value < control.maximum ? 1 : 0.4
        enabled: control.value < control.maximum
        onTriggered: control.valueRequested(Math.min(control.maximum,control.value+control.step))
    }
}

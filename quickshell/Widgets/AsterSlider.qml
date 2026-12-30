pragma ComponentBehavior: Bound
import QtQuick

Row {
    id: control
    required property var theme
    property real value: 0
    property real step: 0.05
    property bool available: true
    property string label: "Nivel"
    signal changed(real value)
    spacing: 8
    function adjust(delta) {
        if (available) changed(Math.max(0,Math.min(1,value+delta*step)))
    }
    ActionChip {
        id: minus
        theme: control.theme; label: "−"
        enabled: control.available && control.value > 0
        onTriggered: control.adjust(-1)
    }
    TouchSlider {
        width: Math.max(48,control.width-minus.width-plus.width-2*control.spacing)
        theme: control.theme; available: control.available; value: control.value
        Accessible.name: control.label
        onChanged: function(value) { control.changed(value) }
    }
    ActionChip {
        id: plus
        theme: control.theme; label: "+"
        enabled: control.available && control.value < 1
        onTriggered: control.adjust(1)
    }
}

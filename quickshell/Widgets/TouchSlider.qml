pragma ComponentBehavior: Bound
import QtQuick
import qs.DCommon.Widgets as Dux

// Normalize the shared DSlider to the shell's 0–1 volume and preference values.
Item {
    id: slider
    required property var theme
    property var ink: null
    property real value: 0
    property bool available: true
    signal changed(real value)
    readonly property bool gamepadFocusable: available
    implicitHeight: 56
    Accessible.role: Accessible.Slider
    Accessible.name: "Volumen"

    function gamepadAdjust(delta) {
        if (available) changed(Math.max(0, Math.min(1, value + delta * 0.05)))
    }

    Dux.DSlider {
        id: control
        anchors.fill: parent
        enabled: slider.available
        minimum: 0
        maximum: 100
        step: 1
        showValue: false
        fillColor: slider.ink ? slider.ink.accent : slider.theme.colors.primary
        fillTextColor: slider.ink ? slider.ink.onAccent : slider.theme.colors.on_primary
        onSliderValueChanged: function(newValue) { slider.changed(newValue / 100) }
        Accessible.name: "Ajustar nivel"
    }
    Binding {
        target: control
        property: "value"
        value: Math.round(Math.max(0, Math.min(1, slider.value)) * 100)
        when: !control.isDragging
        restoreMode: Binding.RestoreBindingOrValue
    }
}

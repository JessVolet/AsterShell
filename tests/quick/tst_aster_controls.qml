import QtQuick
import QtTest
import "../../quickshell/Widgets" as W

Item {
    id: fixture
    width: 640; height: 360
    property var theme: ({reduceMotion:true, colors: {
        primary:"#0044aa", on_primary:"#ffffff", primary_container:"#cce0ff",
        on_primary_container:"#001133", surface:"#ffffff", surface_container_high:"#eeeeee",
        on_surface:"#111111", on_surface_variant:"#444444", outline:"#777777"
    }})
    property string selected: ""
    W.AsterSegmentedControl {
        id: segments
        theme: fixture.theme
        options: [{id:"dark",label:"Oscuro"},{id:"light",label:"Claro"}]
        value: fixture.selected
        onSelected: function(value) { fixture.selected=value }
    }
    W.AsterColorSwatch {
        id: swatch
        y: 80
        theme: fixture.theme
        sample: "#0044aa"; label: "Azul"
        onTriggered: fixture.selected="blue"
    }
    TestCase {
        name: "AsterControls"
        when: windowShown
        function test_selection() {
            fixture.selected="dark"
            compare(segments.value,"dark")
            fixture.selected="light"
            compare(segments.value,"light")
        }
        function test_swatch_activation() {
            swatch.gamepadActivate()
            compare(fixture.selected,"blue")
        }
    }
}

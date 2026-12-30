import QtQuick
import QtQuick.Window
import QtTest
import "../../quickshell/Common" as Common

Item {
    id: fixture
    width: 640; height: 360

    Item { id: homeFocus; width: 80; height: 40 }
    Item { id: panelFocus; x: 100; width: 80; height: 40 }
    Item { id: modalFocus; x: 200; width: 80; height: 40 }
    Common.PanelNavigation {
        id: navigation
        duration: 1
        curve: [0.2, 0, 0, 1, 1, 1]
        focusWindow: fixture.Window.window
        fallbackFocus: homeFocus
    }
    TestCase {
        name: "PanelNavigation"
        when: windowShown

        function init() {
            navigation.modal = ""
            navigation.panel = ""
            navigation.hostedReturns = []
            wait(30)
            homeFocus.forceActiveFocus()
        }
        function test_vapp_chain_returns_in_order() {
            navigation.openHosted("library","")
            panelFocus.forceActiveFocus()
            navigation.openHosted("system","")
            modalFocus.forceActiveFocus()
            navigation.openHosted("clock","")
            compare(navigation.panel,"clock")
            navigation.backHosted()
            compare(navigation.panel,"system")
            navigation.backHosted()
            compare(navigation.panel,"library")
            navigation.backHosted()
            compare(navigation.panel,"")
        }
        function test_panel_returns_focus() {
            navigation.panel = "library"
            panelFocus.forceActiveFocus()
            navigation.panel = "system"
            navigation.panel = ""
            tryCompare(homeFocus, "activeFocus", true)
        }
        function test_modal_returns_to_panel() {
            navigation.panel = "library"
            panelFocus.forceActiveFocus()
            navigation.modal = "editor"
            modalFocus.forceActiveFocus()
            navigation.modal = ""
            tryCompare(panelFocus, "activeFocus", true)
            navigation.panel = ""
            tryCompare(homeFocus, "activeFocus", true)
        }
        function test_hidden_target_uses_fallback() {
            panelFocus.forceActiveFocus()
            navigation.panel = "library"
            panelFocus.visible = false
            navigation.panel = ""
            tryCompare(homeFocus, "activeFocus", true)
            panelFocus.visible = true
        }
        function test_nested_modal_returns_in_order() {
            navigation.panel = "library"
            panelFocus.forceActiveFocus()
            navigation.modal = "editor"
            modalFocus.forceActiveFocus()
            navigation.modal = "confirmation"
            homeFocus.forceActiveFocus()
            navigation.modal = "editor"
            tryCompare(modalFocus, "activeFocus", true)
            navigation.modal = ""
            tryCompare(panelFocus, "activeFocus", true)
            navigation.panel = ""
            tryCompare(homeFocus, "activeFocus", true)
        }
        function test_hosted_app_returns_to_previous_panel() {
            navigation.panel = "system"
            panelFocus.forceActiveFocus()
            navigation.openHosted("software", "")
            compare(navigation.panel, "software")
            modalFocus.forceActiveFocus()
            navigation.backHosted()
            compare(navigation.panel, "system")
            tryCompare(panelFocus, "activeFocus", true)
            navigation.panel = ""
            tryCompare(homeFocus, "activeFocus", true)
        }
        function test_hosted_from_status_uses_underlying_panel() {
            navigation.panel = "system"
            navigation.panel = "status"
            navigation.openHosted("software", "system")
            navigation.backHosted()
            compare(navigation.panel, "system")
            navigation.panel = ""
        }
    }
}

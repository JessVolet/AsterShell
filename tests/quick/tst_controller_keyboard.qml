import QtQuick
import QtTest
import "../../quickshell/Modules/SystemCenter" as System

Item {
    width: 800; height: 500
    property string result: ""
    property var theme: ({colors: {surface:"#202020", surface_container_high:"#333333",
        on_surface:"#ffffff", on_surface_variant:"#dddddd", primary:"#88aaff",
        primary_container:"#445588", on_primary_container:"#ffffff",
        outline_variant:"#666666", scrim:"#000000"}})
    QtObject {
        id: destination
        function applyVirtualText(value) { result = value }
    }
    System.ControllerKeyboard {
        id: keyboard
        anchors.fill: parent
        theme: parent.theme
    }
    TestCase {
        name: "ControllerKeyboard"
        when: windowShown
        function test_edit_and_commit() {
            keyboard.open(destination, "hola", false)
            keyboard.stepCursor(-1)
            keyboard.insertText("ñ")
            keyboard.erase()
            keyboard.gamepadPress("BTN_START")
            compare(result, "hola")
            verify(!keyboard.visible)
        }
        function test_cancel_and_move() {
            result = "original"
            keyboard.open(destination, "secreto", true)
            const x = keyboard.posX
            keyboard.gamepadPress("BTN_SELECT")
            keyboard.gamepadPress("BTN_DPAD_LEFT")
            keyboard.gamepadPress("BTN_EAST")
            compare(keyboard.posX, x)
            keyboard.gamepadPress("BTN_EAST")
            compare(result, "original")
        }
        function test_pages() {
            keyboard.open(destination, "", false)
            keyboard.gamepadPress("BTN_TR")
            compare(keyboard.page, 1)
            keyboard.gamepadPress("BTN_TR")
            compare(keyboard.page, 2)
            keyboard.gamepadPress("BTN_EAST")
        }
    }
}

import QtQuick
import QtTest
import "../../quickshell/Services/secure-lock" as Lock

Item {
    width: 960
    height: 540
    QtObject {
        id: controller
        signal navigation(string code)
    }
    Lock.LockFace {
        id: face
        anchors.fill: parent
        config: ({})
        prompt: "Contraseña"
        feedback: ""
        busy: false
        authenticated: false
        controller: controller
    }
    SignalSpy { id: submitted; target: face; signalName: "submitted" }
    TestCase {
        name: "LockKeyboard"
        when: windowShown
        function test_gamepad_password_entry() {
            const input = findChild(face, "lockPassword")
            const keyboard = findChild(face, "lockKeyboard")
            submitted.clear()
            input.clear()
            input.forceActiveFocus()
            controller.navigation("BTN_SOUTH")
            verify(keyboard.visible)
            controller.navigation("BTN_SOUTH")
            for (let i=0; i<3; ++i) controller.navigation("BTN_DPAD_DOWN")
            for (let i=0; i<4; ++i) controller.navigation("BTN_DPAD_RIGHT")
            controller.navigation("BTN_SOUTH")
            verify(!keyboard.visible)
            controller.navigation("BTN_SOUTH")
            compare(submitted.count, 1)
            compare(submitted.signalArguments[0][0], "q")
        }
        function test_secret_keyboard() {
            const keyboard = findChild(face, "lockKeyboard")
            const button = findChild(face, "lockKeyboardButton")
            const input = findChild(face, "lockPassword")
            verify(!!keyboard && !!button && !!input)
            submitted.clear()
            mouseClick(button)
            verify(keyboard.visible)
            verify(keyboard.secret)
            keyboard.press(0, 0)
            keyboard.press(0, 1)
            keyboard.close(true)
            compare(input.text, "qw")
            compare(keyboard.value, "")
            input.submitEntry()
            compare(submitted.count, 1)
            compare(submitted.signalArguments[0][0], "qw")
            compare(input.text, "")
        }
        function test_cancel_clears_keyboard() {
            const keyboard = findChild(face, "lockKeyboard")
            const button = findChild(face, "lockKeyboardButton")
            const input = findChild(face, "lockPassword")
            input.text = "original"
            mouseClick(button)
            keyboard.press(0, 0)
            keyboard.close(false)
            compare(input.text, "original")
            compare(keyboard.value, "")
            input.clear()
        }
    }
}

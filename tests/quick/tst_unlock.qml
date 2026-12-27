import QtQuick
import QtTest
import "../../quickshell/Widgets" as Widgets

Item {
    width: 640
    height: 360

    Widgets.UnlockControl {
        id: control
        width: 320
        height: 80
        anchors.centerIn: parent
        mode: "buttons"
        ink: ({accent: "#ff99bb", onAccent: "#24151c", soft: "#44303a", text: "#ffffff"})
        wallpaperInk: ({text: "#ffffff", scrim: "#000000"})
    }
    SignalSpy {
        id: completed
        target: control
        signalName: "completed"
    }
    TestCase {
        name: "UnlockControl"
        when: windowShown

        function init() {
            control.mode = "buttons"
            control.reset()
            completed.clear()
        }
        function test_mouse_sequence() {
            const offsets = [control.width / 2 - 84, control.width / 2 - 28,
                             control.width / 2 + 28, control.width / 2 + 84]
            for (const x of offsets)
                mouseClick(control, x, control.height / 2)
            compare(completed.count, 1)
            compare(control.step, 0)
        }
        function test_touch_sequence() {
            const offsets = [control.width / 2 - 84, control.width / 2 - 28,
                             control.width / 2 + 28, control.width / 2 + 84]
            for (const x of offsets) {
                const touch = touchEvent(control)
                touch.press(0, control, x, control.height / 2).commit()
                touch.release(0, control, x, control.height / 2).commit()
            }
            compare(completed.count, 1)
        }
        function test_wrong_sequence_resets() {
            control.press("←")
            compare(control.step, 1)
            control.press("→")
            compare(control.step, 0)
            compare(completed.count, 0)
        }
    }
}

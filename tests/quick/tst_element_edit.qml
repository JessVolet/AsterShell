import QtQuick
import QtTest
import "../../quickshell/Widgets" as Widgets

Item {
    width: 640
    height: 360

    Widgets.ElementHost {
        id: tile
        x: 80; y: 50
        width: 240; height: 180
        element: ({id: "tile", type: "test"})
        meta: null
        services: ({})
        theme: ({colors: {surface_container_low: "#222222", primary: "#ff99bb",
                          primary_container: "#44303a", on_primary_container: "#ffffff"}})
        selected: true
        editing: true
        reduceMotion: true
    }
    SignalSpy { id: began; target: tile; signalName: "dragBegan" }
    SignalSpy { id: moved; target: tile; signalName: "dragMoved" }
    SignalSpy { id: ended; target: tile; signalName: "dragEnded" }
    SignalSpy { id: resizeStart; target: tile; signalName: "resizeBegan" }
    SignalSpy { id: resizeMove; target: tile; signalName: "resizeMoved" }
    SignalSpy { id: resizeEnd; target: tile; signalName: "resizeEnded" }
    SignalSpy { id: settings; target: tile; signalName: "settingsRequested" }

    TestCase {
        name: "ElementEdit"
        when: windowShown
        function init() {
            for (const spy of [began, moved, ended, resizeStart, resizeMove, resizeEnd, settings])
                spy.clear()
        }
        function test_mouse_drag() {
            mousePress(tile, 40, 60)
            mouseMove(tile, 90, 90, 20)
            mouseRelease(tile, 90, 90)
            compare(began.count, 1)
            verify(moved.count > 0)
            compare(ended.count, 1)
            compare(ended.signalArguments[0][0], false)
        }
        function test_touch_resize() {
            const touch = touchEvent(tile)
            touch.press(0, tile, 216, 156).commit()
            touch.move(0, tile, 190, 130).commit()
            touch.release(0, tile, 190, 130).commit()
            compare(resizeStart.count, 1)
            verify(resizeMove.count > 0)
            compare(resizeEnd.count, 1)
            compare(resizeEnd.signalArguments[0][0], false)
        }
        function test_settings() {
            mouseClick(tile, 216, 24)
            compare(settings.count, 1)
            compare(settings.signalArguments[0][0], "tile")
            compare(began.count, 0)
        }
    }
}

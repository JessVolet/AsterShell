import QtQuick
import QtTest
import "../../quickshell/Modules/ControlCenter" as Control
import "../../quickshell/Modules/ControlCenter/ControlCenterGesture.js" as Gesture

Item {
    id: fixture
    width: 640; height: 400
    Control.ControlCenterGesture {
        id: gesture
        reduceMotion: true
    }
    SignalSpy { id: committed; target: gesture; signalName: "committed" }
    TestCase {
        name: "ControlGesture"
        when: windowShown
        function init() { gesture.progress=0; gesture.dragging=false; committed.clear() }
        function test_thresholds() {
            compare(Gesture.progress(0,0),0)
            compare(Gesture.progress(80,-80),0)
            verify(Gesture.progress(-80,80)>0.35)
            compare(Gesture.progress(-900,900),1)
            verify(!Gesture.shouldOpen(0.2,50,500))
            verify(Gesture.shouldOpen(0.2,65,50))
        }
        function test_touch_leaves_corner() {
            const t=touchEvent(fixture)
            t.press(0,fixture,630,10).commit()
            verify(gesture.dragging)
            t.move(0,fixture,500,140).commit()
            wait(30)
            verify(gesture.progress>0.35)
            t.release(0,fixture,500,140).commit()
            compare(committed.count,1)
            compare(gesture.progress,0)
        }
        function test_short_drag_cancels() {
            gesture.begin(10,10)
            gesture.update(9,11)
            gesture.finish(9,11,true)
            compare(committed.count,0)
            compare(gesture.progress,0)
        }
    }
}

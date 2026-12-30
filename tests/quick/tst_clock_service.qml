import QtQuick
import QtTest
import "../../quickshell/Services/System" as System

Item {
    width: 640; height: 360
    QtObject {
        id: prefs
        property bool ready: true
        property string clockAlarmsJson: "[]"
    }
    System.ClockService { id: clock; preferences: prefs }
    TestCase {
        name: "ClockService"
        when: windowShown
        function init() {
            prefs.clockAlarmsJson="[]"
            clock.reset()
            clock.ringing=[]
        }
        function test_stopwatch_survives_pause() {
            clock.start()
            wait(120)
            verify(clock.elapsedMs > 0)
            clock.lap()
            compare(clock.laps.length,1)
            clock.pause()
            const elapsed=clock.elapsedMs
            wait(80)
            compare(clock.elapsedMs,elapsed)
            clock.start()
            wait(100)
            verify(clock.elapsedMs > elapsed)
            clock.reset()
            compare(clock.elapsedMs,0)
        }
        function test_alarm_persistence_and_deduplication() {
            const now=new Date()
            clock.add(now.getHours()*60+now.getMinutes())
            compare(clock.alarms.length,1)
            clock.check()
            compare(clock.ringing.length,1)
            clock.check()
            compare(clock.ringing.length,1)
            verify(JSON.parse(prefs.clockAlarmsJson)[0].lastDate.length > 0)
            const id=clock.alarms[0].id
            clock.toggle(id)
            compare(clock.ringing.length,0)
            clock.remove(id)
            compare(clock.alarms.length,0)
        }
        function test_edit_and_repeat_days() {
            const now=new Date()
            const minute=now.getHours()*60+now.getMinutes()
            const today=1 << ((now.getDay()+6)%7)
            const id=clock.add(minute,127 ^ today,true)
            clock.check()
            compare(clock.ringing.length,0)
            verify(clock.update(id,minute,today,true))
            clock.check()
            compare(clock.ringing.length,1)
            compare(JSON.parse(prefs.clockAlarmsJson)[0].days,today)
            verify(clock.update(id,minute,today,false))
            compare(clock.ringing.length,0)
            verify(!clock.update("missing",minute,today,true))
        }
    }
}

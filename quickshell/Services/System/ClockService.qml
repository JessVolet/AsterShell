pragma ComponentBehavior: Bound
import QtQuick
import "ClockLogic.js" as Logic

Item {
    id: clock
    visible: false
    required property var preferences
    property var now: new Date()
    readonly property var alarms: Logic.parse(preferences.clockAlarmsJson)
    property var ringing: []
    property double baseMs: 0
    property double startedAt: 0
    property double tickMs: 0
    property var laps: []
    readonly property bool running: startedAt > 0
    readonly property double elapsedMs: Logic.elapsed(baseMs,startedAt,tickMs)
    signal alarmTriggered(string id, string time)
    signal soundRequested()
    function save(values) { preferences.clockAlarmsJson=JSON.stringify(values) }
    function add(minute, days, enabled) {
        if (alarms.length >= 32) return
        const values=alarms.slice()
        let id=String(Date.now())+"-"+String(Math.floor(Math.random()*1000000))
        while (values.some(a => a.id === id)) id+="0"
        values.push({id:id,minute:Logic.normalizeMinute(minute),days:Logic.daysMask(days),enabled:enabled !== false,lastDate:""})
        save(values)
        return id
    }
    function update(id, minute, days, enabled) {
        if (!alarms.some(a => a.id === id)) return false
        const nextMinute=Logic.normalizeMinute(minute)
        save(alarms.map(a => a.id === id ? Object.assign({},a,{
            minute:nextMinute, days:Logic.daysMask(days), enabled:enabled === true,
            lastDate:a.minute === nextMinute ? a.lastDate : ""
        }) : a))
        if (!enabled) dismiss(id)
        return true
    }
    function toggle(id) {
        const wasEnabled=alarms.some(a => a.id === id && a.enabled)
        save(alarms.map(a => a.id === id ? Object.assign({},a,{enabled:!a.enabled}) : a))
        if (wasEnabled) dismiss(id)
    }
    function remove(id) {
        save(alarms.filter(a => a.id !== id))
        dismiss(id)
    }
    function dismiss(id) { ringing=ringing.filter(value => value !== id) }
    function check() {
        now=new Date()
        if (!preferences.ready) return
        const result=Logic.due(alarms,now)
        if (!result.fired.length) return
        save(result.alarms)
        ringing=ringing.concat(result.fired.filter(id => !ringing.includes(id)))
        for (const id of result.fired) {
            const alarm=result.alarms.find(a => a.id === id)
            alarmTriggered(id,Logic.timeText(alarm.minute))
        }
    }
    function playAlarm() {
        if (ringing.length) soundRequested()
    }
    onRingingChanged: if (ringing.length) playAlarm()
    Timer {
        interval: 5000
        running: clock.ringing.length > 0
        repeat: true
        onTriggered: clock.playAlarm()
    }
    function start() {
        if (running) return
        tickMs=Date.now()
        startedAt=tickMs
    }
    function pause() {
        if (!running) return
        baseMs=Logic.elapsed(baseMs,startedAt,Date.now())
        startedAt=0
        tickMs=Date.now()
    }
    function reset() { startedAt=0; baseMs=0; tickMs=0; laps=[] }
    function lap() {
        if (running) laps=[Logic.elapsed(baseMs,startedAt,Date.now())].concat(laps).slice(0,100)
    }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: clock.check() }
    Timer { interval: 50; running: clock.running; repeat: true; onTriggered: clock.tickMs=Date.now() }
}

const test = require('node:test')
const assert = require('node:assert/strict')
const C = require('../quickshell/Services/System/ClockLogic.js')

test('alarm times wrap across midnight and format consistently', () => {
  assert.equal(C.timeText(-1), '23:59')
  assert.equal(C.timeText(1440), '00:00')
  assert.equal(C.timeText(9*60+5), '09:05')
})
test('stopwatch accumulates across pauses without negative intervals', () => {
  assert.equal(C.elapsed(1200, 1000, 1800), 2000)
  assert.equal(C.elapsed(1200, 0, 9000), 1200)
  assert.equal(C.elapsed(1200, 2000, 1000), 1200)
  assert.equal(C.stopwatchText(612340), '10:12.34')
})
test('daily alarms fire once per local day and skip disabled alarms', () => {
  const alarms = [{id:'a',minute:90,enabled:true,lastDate:''},{id:'b',minute:90,enabled:false,lastDate:''}]
  const first=C.due(alarms,new Date(2026,11,29,1,30,15))
  assert.deepEqual(first.fired,['a'])
  assert.deepEqual(C.due(first.alarms,new Date(2026,11,29,1,30,55)).fired,[])
  assert.deepEqual(C.due(first.alarms,new Date(2026,11,30,1,30)).fired,['a'])
  assert.equal(alarms[0].lastDate,'')
})
test('invalid persisted alarms are discarded', () => {
  assert.deepEqual(C.parse('{'),[])
  const values=C.parse(JSON.stringify([{id:'a',minute:5,enabled:true},{id:'a',minute:6},{id:'b',minute:1440},null]))
  assert.equal(values.length,1)
  assert.equal(values[0].minute,5)
})
test('legacy alarms repeat daily and selected weekdays use local dates', () => {
  const legacy=C.parse('[{"id":"old","minute":90,"enabled":true}]')[0]
  assert.equal(legacy.days,127)
  const monday={...legacy,days:1}
  assert.equal(C.dayText(1),'L')
  assert.equal(C.dayText(127),'Todos los días')
  assert.deepEqual(C.due([monday],new Date(2026,11,28,1,30)).fired,['old'])
  assert.deepEqual(C.due([monday],new Date(2026,11,29,1,30)).fired,[])
  assert.deepEqual(C.due([{...legacy,days:64}],new Date(2026,11,27,1,30)).fired,['old'])
  assert.equal(C.daysMask(0),127)
  assert.equal(C.daysMask(128),127)
})

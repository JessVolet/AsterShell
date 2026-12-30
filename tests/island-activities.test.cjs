const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const vm = require('node:vm')
const context = {}
vm.runInNewContext(fs.readFileSync('quickshell/Services/System/IslandActivities.js','utf8').replace('.pragma library',''), context)
const plain = x => JSON.parse(JSON.stringify(x))
test('normaliza actividades y conserva orden y visibilidad', () => {
    const items = plain(context.normalize('[{"id":"calendar","visible":false},{"id":"calendar"},{"id":"unknown"}]'))
    assert.deepEqual(items.map(i=>i.id), ['calendar','battery','notifications'])
    assert.equal(items[0].visible, false)
    assert.equal(plain(context.move(items, 0, 1))[1].id, 'calendar')
})
test('recupera preferencias inválidas', () => {
    assert.equal(context.normalize('{').length, 3)
    assert.equal(context.move([], -1, 1).length, 3)
})

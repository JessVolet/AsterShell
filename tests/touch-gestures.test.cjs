const test = require('node:test')
const assert = require('node:assert/strict')
const tg = require('../quickshell/Services/Input/TouchGestures.js')

test('two-finger horizontal swipes navigate columns', () => {
    const s = tg.createState()
    assert.equal(tg.feed(s, { type: 'down', id: 0, x: 200, y: 300, timeMs: 0 }), null)
    assert.equal(tg.feed(s, { type: 'down', id: 1, x: 240, y: 300, timeMs: 10 }), null)
    tg.feed(s, { type: 'move', id: 0, x: 100, y: 300, timeMs: 70 })
    assert.equal(tg.feed(s, { type: 'move', id: 1, x: 140, y: 300, timeMs: 80 }), 'column-right')
    // Already fired; further movement does not re-trigger.
    assert.equal(tg.feed(s, { type: 'move', id: 1, x: 120, y: 300, timeMs: 120 }), null)
    assert.equal(tg.feed(s, { type: 'up', id: 0, timeMs: 150 }), null)
    assert.equal(tg.feed(s, { type: 'up', id: 1, timeMs: 160 }), null)

    assert.equal(tg.feed(s, { type: 'down', id: 0, x: 100, y: 300, timeMs: 200 }), null)
    assert.equal(tg.feed(s, { type: 'down', id: 1, x: 140, y: 300, timeMs: 210 }), null)
    tg.feed(s, { type: 'move', id: 0, x: 220, y: 300, timeMs: 270 })
    assert.equal(tg.feed(s, { type: 'move', id: 1, x: 260, y: 300, timeMs: 280 }), 'column-left')
})

test('two-finger vertical swipes navigate workspaces', () => {
    const s = tg.createState()
    tg.feed(s, { type: 'down', id: 0, x: 300, y: 400, timeMs: 0 })
    tg.feed(s, { type: 'down', id: 1, x: 340, y: 400, timeMs: 10 })
    assert.equal(tg.feed(s, { type: 'move', id: 0, x: 300, y: 200, timeMs: 90 }), 'workspace-down')
    tg.feed(s, { type: 'up', id: 0, timeMs: 120 })
    tg.feed(s, { type: 'up', id: 1, timeMs: 130 })

    tg.feed(s, { type: 'down', id: 0, x: 300, y: 200, timeMs: 200 })
    tg.feed(s, { type: 'down', id: 1, x: 340, y: 200, timeMs: 210 })
    assert.equal(tg.feed(s, { type: 'move', id: 0, x: 300, y: 400, timeMs: 290 }), 'workspace-up')
})

test('three-finger quick tap triggers action and ignores slow holds or drags', () => {
    const s = tg.createState()
    tg.feed(s, { type: 'down', id: 0, x: 100, y: 100, timeMs: 0 })
    tg.feed(s, { type: 'down', id: 1, x: 140, y: 100, timeMs: 5 })
    tg.feed(s, { type: 'down', id: 2, x: 180, y: 100, timeMs: 10 })
    tg.feed(s, { type: 'up', id: 0, timeMs: 120 })
    tg.feed(s, { type: 'up', id: 1, timeMs: 130 })
    assert.equal(tg.feed(s, { type: 'up', id: 2, timeMs: 140 }), 'three-finger-tap')

    // Slow hold ignored.
    tg.feed(s, { type: 'down', id: 0, x: 100, y: 100, timeMs: 500 })
    tg.feed(s, { type: 'down', id: 1, x: 140, y: 100, timeMs: 505 })
    tg.feed(s, { type: 'down', id: 2, x: 180, y: 100, timeMs: 510 })
    tg.feed(s, { type: 'up', id: 0, timeMs: 1000 })
    tg.feed(s, { type: 'up', id: 1, timeMs: 1010 })
    assert.equal(tg.feed(s, { type: 'up', id: 2, timeMs: 1020 }), null)
})

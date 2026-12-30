const test = require('node:test')
const assert = require('node:assert/strict')
const {descriptor} = require('../quickshell/Modules/InternalApps.js')

test('only bundled hosted applications have loadable sources', () => {
    for (const id of ['recent', 'software', 'clock']) {
        const app = descriptor(id)
        assert.equal(app.kind, 'vapp')
        assert.equal(app.lifecycle, 'hosted')
        assert.match(app.source, /^[A-Za-z]+\/[A-Za-z]+\.qml$/)
    }
    for (const id of ['library', 'system']) {
        assert.equal(descriptor(id).kind, 'vapp')
        assert.equal(descriptor(id).lifecycle, 'resident')
    }
    for (const id of ['home', 'notes', 'media'])
        assert.notEqual(descriptor(id).lifecycle, 'hosted')
    assert.equal(descriptor('__proto__'), null)
    assert.equal(descriptor('../external'), null)
})

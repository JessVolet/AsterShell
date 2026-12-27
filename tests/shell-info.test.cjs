const test = require('node:test')
const assert = require('node:assert/strict')
const info = require('../quickshell/Services/ShellInfo.js')

test('stable release versions compare numerically', () => {
    assert.equal(info.compareVersions('v0.10.0', '0.9.9'), 1)
    assert.equal(info.compareVersions('0.1.0', 'v0.1.0'), 0)
    assert.equal(info.compareVersions('0.1.0', '1.0.0'), -1)
    assert.equal(info.compareVersions('v1.0.0-rc.1', '1.0.0'), null)
    assert.equal(info.compareVersions('', info.version), null)
})

const test = require('node:test')
const assert = require('node:assert/strict')
const policy = require('../quickshell/Services/System/NotificationPolicy.js')

test('normaliza y conserva reglas independientes', () => {
    const first = policy.update('{}', ' Steam ', 'silent')
    const second = policy.update(first, 'Discord', 'ignore')
    assert.equal(policy.mode(policy.parse(second), 'STEAM'), 'silent')
    assert.equal(policy.mode(policy.parse(second), 'Discord'), 'ignore')
    assert.equal(policy.mode(policy.parse(policy.update(second, 'steam', 'normal')), 'steam'), 'normal')
    assert.equal(policy.mode(policy.parse(second), ''), 'normal')
})
test('descarta datos inválidos y claves especiales no alteran el prototipo', () => {
    assert.deepEqual(policy.parse('broken'), {})
    assert.equal(policy.mode(policy.parse('{"x":"invalid"}'), 'x'), 'normal')
    assert.equal(policy.mode(policy.parse('{"__proto__":"silent"}'), '__proto__'), 'silent')
})

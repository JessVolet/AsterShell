const test = require('node:test')
const assert = require('node:assert/strict')
const focus = require('../quickshell/Services/GamepadFocus.js')

function button(x, y, state) {
    return {
        visible: true, enabled: true, opacity: 1, width: 40, height: 40,
        gamepadFocusable: true, children: [], activeFocus: false,
        mapToItem(scope, dx, dy) { return {x: x+dx, y: y+dy} },
        forceActiveFocus() {
            state.buttons.forEach(b => { b.activeFocus = false })
            this.activeFocus = true
        },
        gamepadActivate() { state.activations++ },
        gamepadAdjust(delta) { state.adjustment += delta }
    }
}

test('navegación espacial, activación y ajuste', () => {
    const state = {buttons: [], activations: 0, adjustment: 0}
    state.buttons = [button(0, 0, state), button(60, 0, state), button(0, 60, state)]
    const scope = {visible: true, enabled: true, opacity: 1, children: state.buttons}
    assert.equal(focus.move(scope, 1, 0), state.buttons[0])
    assert.equal(focus.move(scope, 1, 0), state.buttons[1])
    assert.equal(focus.move(scope, -1, 0), state.buttons[0])
    assert.equal(focus.move(scope, 0, 1), state.buttons[2])
    focus.activate(scope)
    assert.equal(state.activations, 1)
    assert.equal(focus.adjust(scope, -1), true)
    assert.equal(state.adjustment, -1)
})
test('ignora controles ocultos y deshabilitados', () => {
    const state = {buttons: []}
    const a = button(0, 0, state), b = button(60, 0, state), c = button(120, 0, state)
    b.visible = false
    c.enabled = false
    const scope = {visible: true, enabled: true, opacity: 1, children: [a,b,c]}
    assert.deepEqual(focus.targets(scope), [a])
})

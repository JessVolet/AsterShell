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

test('prioriza la fila o columna alineada y respeta la dirección', () => {
    const rect = (x,y,width,height) => ({x,y,width,height})
    const origin = rect(0,0,200,80)
    const diagonal = {rect:rect(205,100,40,40)}
    const aligned = {rect:rect(300,20,60,40)}
    const behind = {rect:rect(-80,0,40,40)}
    assert.equal(focus.choose(origin,[diagonal,behind,aligned],1,0),aligned)
    assert.equal(focus.choose(origin,[diagonal,behind,aligned],-1,0),behind)
    assert.equal(focus.choose(origin,[behind],0,1),null)
})
test('elige el vecino inmediato entre controles de distinto tamaño', () => {
    const origin = {x:0,y:0,width:40,height:160}
    const near = {rect:{x:50,y:80,width:200,height:40}}
    const far = {rect:{x:300,y:50,width:40,height:40}}
    assert.equal(focus.choose(origin,[far,near],1,0),near)
})
test('evita saltar a hijos anidados dentro de la misma tarjeta y a capas casi transparentes', () => {
    const state = {buttons: []}
    const card = button(0, 0, state)
    card.width = 400; card.height = 180
    const inner = button(20, 100, state)
    inner.parent = card
    card.children = [inner]
    const next = button(440, 20, state)
    const fading = button(420, 10, state)
    fading.opacity = 0.005
    const scope = {visible: true, enabled: true, opacity: 1, children: [card, next, fading]}
    card.forceActiveFocus()
    assert.deepEqual(focus.targets(scope), [card, inner, next])
    assert.equal(focus.move(scope, 1, 0), next)
})
test('prefiere seguir en la misma fila aunque haya un hueco amplio antes de saltar en diagonal', () => {
    const origin = {x:0,y:0,width:120,height:60}
    const diagonal = {rect:{x:140,y:80,width:120,height:60}}
    const sameRow = {rect:{x:380,y:0,width:120,height:60}}
    assert.equal(focus.choose(origin,[diagonal,sameRow],1,0),sameRow)
})

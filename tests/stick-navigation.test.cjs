const test = require('node:test')
const assert = require('node:assert/strict')
const {cardinalDirection} = require('../quickshell/Services/Input/StickNavigation.js')

test('convierte ejes normalizados en direcciones cardinales', () => {
    assert.equal(cardinalDirection(0.8, 0), 'right')
    assert.equal(cardinalDirection(-0.8, 0), 'left')
    assert.equal(cardinalDirection(0, 0.8), 'up')
    assert.equal(cardinalDirection(0, -0.8), 'down')
    assert.equal(cardinalDirection(0.8, 0.4), 'right')
    assert.equal(cardinalDirection(0.4, 0.8), 'up')
})

test('aplica zona muerta radial y umbral de entrada', () => {
    assert.equal(cardinalDirection(0.1, 0.1), null)
    assert.equal(cardinalDirection(0.25, 0), null)
    assert.equal(cardinalDirection(0.3, 0), null)
    assert.equal(cardinalDirection(0.34, 0), 'right')
    assert.equal(cardinalDirection(0.5, 0, null, 0.2, 0), 'right')
})

test('mantiene la dirección previa dentro de la histéresis', () => {
    assert.equal(cardinalDirection(0.5, 0.53, 'right'), 'right')
    assert.equal(cardinalDirection(0.5, 0.6, 'right'), 'up')
    assert.equal(cardinalDirection(0.2, 0.8, 'right'), 'up')
    assert.equal(cardinalDirection(0, 0, 'up'), null)
})

test('limita ejes y gestiona valores no finitos sin mutar entradas', () => {
    const axes = {x: 2, y: -0.1}
    assert.equal(cardinalDirection(axes.x, axes.y), 'right')
    assert.deepEqual(axes, {x: 2, y: -0.1})
    assert.equal(cardinalDirection(NaN, Infinity), null)
    assert.equal(cardinalDirection(-2, 0), 'left')
})

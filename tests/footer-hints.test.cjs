const test = require("node:test")
const assert = require("node:assert/strict")
const hints = require("../quickshell/Services/FooterHints.js")

test("normalizes legacy and structured hints", () => {
    assert.deepEqual(hints.normalize(["A  Abrir", {key:"B",label:"Volver",priority:4}]), [
        {key:"A",label:"Abrir",priority:1}, {key:"B",label:"Volver",priority:4}
    ])
})

test("preserves essential actions and order when space is limited", () => {
    const source=[{key:"✥",label:"Navegar",priority:1},{key:"A",label:"Abrir",priority:3},
        {key:"B",label:"Volver",priority:4}]
    const fitted=hints.fit(source,26,(s) => s.length,2)
    assert.deepEqual(fitted.map(h => h.key),["A","B"])
    assert.equal(source.length,3)
})

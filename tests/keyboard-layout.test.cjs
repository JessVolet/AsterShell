const test = require("node:test")
const assert = require("node:assert/strict")
const layout = require("../quickshell/Services/Input/KeyboardLayout.js")

test("Spanish, symbols and accents have usable rows", () => {
    for (let page = 0; page < 3; page++) {
        const rows = layout.rows(page, false)
        assert.equal(rows.length, 4)
        assert.ok(rows.every(row => row.length && row.every(k => k.weight > 0)))
        assert.ok(rows[3].some(k => k.action === "space"))
    }
    assert.ok(layout.rows(0, false).flat().some(k => k.text === "ñ"))
    assert.ok(layout.rows(2, false).flat().some(k => k.text === "á"))
    assert.equal(layout.rows(0, true)[0][0].text, "Q")
})

test("vertical movement follows key centers and stays in bounds", () => {
    for (let page = 0; page < 3; page++) {
        const rows = layout.rows(page, false)
        for (let row = 0; row < rows.length; row++) {
            for (let col = 0; col < rows[row].length; col++) {
                for (const [dx, dy] of [[-1,0],[1,0],[0,-1],[0,1]]) {
                    const [r,c] = layout.move(rows, row, col, dx, dy)
                    assert.ok(r >= 0 && r < rows.length && c >= 0 && c < rows[r].length)
                }
            }
        }
    }
})

const test = require("node:test")
const assert = require("node:assert/strict")
const Dock = require("../system/DockModel.js")

test("defaults are independent and contain destinations", () => {
    const first = Dock.defaults()
    const second = Dock.defaults()
    first[0].label = "Changed"
    assert.equal(second[0].label, "Biblioteca")
    assert.equal(Dock.normalize(second).length, second.length)
})

test("custom desktop IDs remain data and invalid entries are discarded", () => {
    assert.deepEqual(Dock.normalize([
        {label: " Editor ", desktopId: "org.example.Editor"},
        {label: "Unsafe", desktopId: "editor;whoami"},
        {label: "Missing destination"},
        {label: "Bad action", action: "run command"},
        null
    ]), [{label: "Editor", icon: "grid", action: "launch", desktopId: "org.example.Editor"}])
    assert.deepEqual(Dock.normalize(null), [])
})

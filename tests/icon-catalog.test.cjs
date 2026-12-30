const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const vm = require("node:vm")
const root = path.resolve(__dirname, "..")
const read = file => fs.readFileSync(path.join(root, file), "utf8")
function load(file, context = {}) {
    const source = read(file).replace(/^\.(pragma|import).*$/gm, "")
    vm.runInNewContext(source, context, {filename:file})
    return context
}
const base = "quickshell/Services/Icons/"
const catalog = JSON.parse(read("docs/icons/material-catalog.json"))
const roles = load(base + "MaterialRoles.js").roles
const originalRoles = JSON.parse(read("dev/icons/roles.json"))
const legacy = load("quickshell/Widgets/IconPaths.js")
const packs = Object.fromEntries(["Round","Filled","Outlined","Sharp"].map(style =>
    [style, load(base + "Packs/Material" + style + ".js")]))
const registry = load(base + "IconRegistry.js", {Legacy:legacy, Roles:{roles}, Material:packs.Round})

test("all original names are classified and present in every runtime style", () => {
    assert.equal(catalog.icons.length, 2122)
    assert.equal(new Set(catalog.icons.map(i => i.name)).size, catalog.icons.length)
    for (const icon of catalog.icons) {
        assert.ok(icon.category && icon.category !== "general", icon.name)
        for (const [style, pack] of Object.entries(packs)) {
            const paths = pack.paths[icon.name]
            assert.ok(paths?.length, style + "/" + icon.name)
            for (const p of paths) {
                assert.match(p.d, /^[Mm]/)
                assert.doesNotMatch(p.d, /NaN|undefined/)
                assert.equal(typeof p.odd, "boolean")
            }
        }
    }
})

test("semantic roles resolve to the catalog and preserve legacy icons", () => {
    for (const [group, entries] of Object.entries(originalRoles)) {
        for (const [role, name] of Object.entries(entries)) {
            const id = group + "." + role
            assert.equal(roles[id], name)
            assert.ok(registry.resolve(id).length, id)
            assert.ok(catalog.icons.find(i => i.name === name).roles.includes(id), id)
        }
    }
    assert.ok(registry.resolve("brand").length)
    assert.ok(registry.resolve("brand", "unknown").length)
    assert.ok(registry.resolve("material:settings").length)
    assert.equal(registry.resolve("does.not.exist").length, 0)
    assert.equal(registry.resolve("constructor").length, 0)
})

.pragma library
.import "../../Widgets/IconPaths.js" as Legacy
.import "MaterialRoles.js" as Roles
.import "Packs/MaterialRound.js" as Material

// Pack adapters expose paths keyed by icon name and optional semantic roles.
// Paths use a 24 × 24 viewBox and arrays of { d, odd }.
var packs = {
    material: { paths: Material.paths, roles: Roles.roles }
}

function has(object, key) {
    return !!object && Object.prototype.hasOwnProperty.call(object, key)
}

function canonicalName(name) {
    const id = String(name || "")
    return has(Roles.roles, id) ? Roles.roles[id] :
        (id.startsWith("material:") ? id.slice(9) : id)
}

function resolve(name, pack) {
    if (!name) return []
    const id = String(name)
    const selected = has(packs, pack || "material") ? (pack || "material") : "material"
    // Existing shell icons and the brand retain their original geometry.
    if (selected === "material" && has(Legacy.paths, id))
        return Legacy.paths[id].map(function(d) { return {d:d, odd:true} })

    const adapter = has(packs, selected) ? packs[selected] : packs.material
    if (has(adapter.roles, id) && has(adapter.paths, adapter.roles[id]))
        return adapter.paths[adapter.roles[id]]
    if (has(adapter.paths, id)) return adapter.paths[id]
    const canonical = canonicalName(id)
    // Missing roles in another pack fall back to Material.
    return has(Material.paths, canonical) ? Material.paths[canonical] : []
}

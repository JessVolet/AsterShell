.pragma library

var defaults = [
    {id: "battery", label: "Batería", visible: true},
    {id: "calendar", label: "Fecha y hora", visible: true},
    {id: "notifications", label: "Notificaciones", visible: true}
]
function normalize(raw) {
    var input
    try { input = typeof raw === "string" ? JSON.parse(raw) : raw } catch (_) { input = [] }
    if (!Array.isArray(input)) input = []
    var result = [], seen = {}
    function add(id, visible) {
        var known = defaults.filter(function(d) { return d.id === id })[0]
        if (!known || seen[id]) return
        seen[id] = true
        result.push({id: id, label: known.label, visible: visible !== false})
    }
    input.forEach(function(item) { if (item && typeof item.id === "string") add(item.id, item.visible) })
    defaults.forEach(function(item) { add(item.id, true) })
    return result
}
function move(items, index, delta) {
    var result = normalize(items), next = index + delta
    if (index < 0 || index >= result.length || next < 0 || next >= result.length) return result
    var item = result.splice(index, 1)[0]
    result.splice(next, 0, item)
    return result
}

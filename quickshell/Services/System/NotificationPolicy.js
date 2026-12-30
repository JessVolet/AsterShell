// Application names are the identity exposed by the notification protocol.
function key(name) {
    return String(name || "").trim().toLowerCase().slice(0, 120)
}
function parse(json) {
    let input
    try { input = JSON.parse(json || "{}") } catch (_) { return {} }
    if (!input || typeof input !== "object" || Array.isArray(input)) return {}
    const rules = Object.create(null)
    for (const name of Object.keys(input).slice(0, 200)) {
        const id = key(name)
        if (id && (input[name] === "silent" || input[name] === "ignore"))
            rules[id] = input[name]
    }
    return rules
}
function mode(rules, name) {
    const id = key(name)
    return id && rules && (rules[id] === "silent" || rules[id] === "ignore") ? rules[id] : "normal"
}
function update(json, name, value) {
    const rules = parse(json)
    const id = key(name)
    if (!id) return JSON.stringify(rules)
    if (value === "silent" || value === "ignore") rules[id] = value
    else delete rules[id]
    return JSON.stringify(rules)
}
if (typeof module !== "undefined") module.exports = {key, parse, mode, update}

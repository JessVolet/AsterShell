var tabs = ["overview","tdp","wifi","bt","audio"]
var defaults = ["wifi","bt","tdp","audio"]
function normalizeOrder(value) {
    const result = []
    if (Array.isArray(value)) value.forEach(function(id) {
        if (defaults.indexOf(id) >= 0 && result.indexOf(id) < 0) result.push(id)
    })
    defaults.forEach(function(id) { if (result.indexOf(id) < 0) result.push(id) })
    return result
}
function moveOrder(value, from, to) {
    const result = normalizeOrder(value)
    if (from < 0 || to < 0 || from >= result.length || to >= result.length) return result
    const id = result.splice(from,1)[0]
    result.splice(to,0,id)
    return result
}
function nextTab(current, step) {
    const i = Math.max(0,tabs.indexOf(current))
    return tabs[(i+step%tabs.length+tabs.length)%tabs.length]
}
function clamp(value) { return Math.max(0,Math.min(1,Number(value) || 0)) }
function sliderStep(value, direction, repeat) {
    return Math.round(clamp(value+Math.sign(direction)*(repeat ? 0.10 : 0.05))*100)/100
}
if (typeof module !== "undefined") module.exports = {tabs,defaults,normalizeOrder,moveOrder,nextTab,clamp,sliderStep}

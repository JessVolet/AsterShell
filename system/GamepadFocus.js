// Focus only explicit gamepad targets in the active visual layer.
function targets(scope) {
    const result = []
    function visit(item) {
        if (!item || !item.visible || !item.enabled || item.opacity === 0) return
        if (item.gamepadFocusable === true && item.width > 0 && item.height > 0) result.push(item)
        const children = item.children || []
        for (let i = 0; i < children.length; i++) visit(children[i])
    }
    visit(scope)
    return result
}
function center(item, scope) {
    return item.mapToItem(scope, item.width/2, item.height/2)
}
function focus(item) {
    if (!item) return null
    item.forceActiveFocus()
    let parent = item.parent
    while (parent) {
        if (parent.contentItem && typeof parent.contentY === "number" && parent.contentHeight > parent.height) {
            const point = item.mapToItem(parent.contentItem, 0, 0)
            if (point.y < parent.contentY) parent.contentY = Math.max(0, point.y-8)
            else if (point.y+item.height > parent.contentY+parent.height)
                parent.contentY = Math.min(parent.contentHeight-parent.height, point.y+item.height-parent.height+8)
        }
        parent = parent.parent
    }
    return item
}
function current(items) {
    return items.find(function(item) { return item.activeFocus }) || null
}
function move(scope, dx, dy) {
    const items = targets(scope)
    const from = current(items)
    if (!from) return focus(items[0])
    const origin = center(from, scope)
    let best = null, score = Infinity
    items.forEach(function(item) {
        if (item === from) return
        const point = center(item, scope)
        const x = point.x-origin.x, y = point.y-origin.y
        const forward = dx ? x*dx : y*dy
        const cross = Math.abs(dx ? y : x)
        if (forward < 1) return
        const distance = forward + cross*2.5
        if (distance < score) { score = distance; best = item }
    })
    return focus(best || from)
}
function activate(scope) {
    const items = targets(scope)
    const item = current(items) || focus(items[0])
    if (item && typeof item.gamepadActivate === "function") item.gamepadActivate()
}
function adjust(scope, delta) {
    const item = current(targets(scope))
    if (!item || typeof item.gamepadAdjust !== "function") return false
    item.gamepadAdjust(delta)
    return true
}
if (typeof module !== "undefined") module.exports = {targets, move, activate, adjust}

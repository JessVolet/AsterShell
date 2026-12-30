// Choose a neighbor in the requested direction using rectangular bounds.
function choose(origin, candidates, dx, dy) {
    if (!origin || (!dx && !dy)) return null
    const horizontal = !!dx, sign = horizontal ? dx : dy
    const along = r => horizontal ? r.x : r.y
    const size = r => horizontal ? r.width : r.height
    const cross = r => horizontal ? r.y : r.x
    const breadth = r => horizontal ? r.height : r.width
    const originStart = along(origin), originEnd = originStart + size(origin)
    const originCenter = originStart + size(origin) / 2
    const originCrossStart = cross(origin), originCrossEnd = originCrossStart + breadth(origin)
    const originCrossCenter = originCrossStart + breadth(origin) / 2
    let best = null, bestScore = Infinity
    for (const candidate of candidates) {
        const r = candidate.rect
        const candStart = along(r), candEnd = candStart + size(r)
        const candCenter = candStart + size(r) / 2
        const forward = (candCenter - originCenter) * sign
        if (forward <= 1) continue
        const edgeGap = sign > 0 ? Math.max(0, candStart - originEnd) : Math.max(0, originStart - candEnd)
        const candCrossStart = cross(r), candCrossEnd = candCrossStart + breadth(r)
        const crossDistance = Math.abs((candCrossStart + breadth(r) / 2) - originCrossCenter)
        const crossGap = Math.max(0, candCrossStart - originCrossEnd, originCrossStart - candCrossEnd)
        const overlap = Math.min(candCrossEnd, originCrossEnd) - Math.max(candCrossStart, originCrossStart)
        const lanePenalty = overlap > 0 ? 0 : (320 + crossGap * 4)
        const score = edgeGap * 1.2 + forward * 0.1 + crossDistance * 0.3 + lanePenalty
        if (score < bestScore) { bestScore = score; best = candidate }
    }
    return best
}
function isRelated(a, b) {
    let p = a.parent
    while (p) { if (p === b) return true; p = p.parent }
    p = b.parent
    while (p) { if (p === a) return true; p = p.parent }
    return false
}
function bounds(item, scope) {
    const a = item.mapToItem(scope, 0, 0)
    const b = item.mapToItem(scope, item.width, item.height)
    return {x: Math.min(a.x,b.x), y: Math.min(a.y,b.y), width: Math.abs(b.x-a.x), height: Math.abs(b.y-a.y)}
}

// Focus only explicit gamepad targets in the active visual layer.
function targets(scope) {
    const result = []
    function visit(item) {
        if (!item || !item.visible || !item.enabled || item.opacity <= 0.01) return
        if (item.gamepadFocusable === true && item.width > 0 && item.height > 0) {
            result.push(item)
            if (item.gamepadSkipChildren === true) return
        }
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
        if (typeof parent.revealFocusItem === "function") {
            parent.revealFocusItem(item)
        } else if (parent.contentItem && typeof parent.contentY === "number" && parent.contentHeight > parent.height) {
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
    const origin = bounds(from, scope)
    const candidates = items
        .filter(item => item !== from && !isRelated(item, from))
        .map(item => ({item, rect: bounds(item, scope)}))
    const best = choose(origin, candidates, dx, dy)
    return focus(best ? best.item : from)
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
if (typeof module !== "undefined") module.exports = {targets, move, activate, adjust, choose, bounds}

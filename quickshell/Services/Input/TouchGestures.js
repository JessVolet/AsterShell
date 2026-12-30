// Pure state machine for multi-touch navigation gestures.
// Supports:
//   - 2-finger horizontal swipe -> window/column switch
//   - 2-finger vertical swipe   -> workspace switch
//   - 3-finger quick tap        -> action trigger (e.g., virtual keyboard / keybinding)

function createState() {
    return {
        points: {},
        starts: {},
        maxMove: 0,
        peakFingers: 0,
        startCenter: null,
        startTime: 0,
        fired: false
    }
}

function keysCount(obj) {
    let n = 0
    for (const k in obj) {
        if (Object.prototype.hasOwnProperty.call(obj, k)) n++
    }
    return n
}

function centroid(points) {
    let sx = 0, sy = 0, n = 0
    for (const k in points) {
        if (!Object.prototype.hasOwnProperty.call(points, k)) continue
        sx += points[k].x
        sy += points[k].y
        n++
    }
    return n > 0 ? { x: sx / n, y: sy / n, count: n } : null
}

function reset(state) {
    state.points = {}
    state.starts = {}
    state.maxMove = 0
    state.peakFingers = 0
    state.startCenter = null
    state.startTime = 0
    state.fired = false
}

// Feed a touch event: { type: "down"|"move"|"up"|"cancel", id, x, y, timeMs }
// Returns an action string or null:
//   "column-left" | "column-right" | "workspace-up" | "workspace-down" | "three-finger-tap"
function feed(state, ev, opts) {
    const options = opts || {}
    const swipeThreshold = typeof options.swipeThreshold === "number" ? options.swipeThreshold : 80
    const tapMaxMove = typeof options.tapMaxMove === "number" ? options.tapMaxMove : 32
    const tapMaxMs = typeof options.tapMaxMs === "number" ? options.tapMaxMs : 350

    if (!ev || !ev.type) return null
    if (ev.type === "cancel") {
        reset(state)
        return null
    }

    const id = String(ev.id)
    if (ev.type === "down") {
        const pt = { x: Number(ev.x) || 0, y: Number(ev.y) || 0 }
        state.points[id] = pt
        state.starts[id] = { x: pt.x, y: pt.y }
        const count = keysCount(state.points)
        if (count > state.peakFingers) state.peakFingers = count
        if (count >= 3 && !state.startCenter) {
            state.startCenter = centroid(state.points)
            state.startTime = Number(ev.timeMs) || 0
        }
        return null
    }

    if (ev.type === "move") {
        if (!Object.prototype.hasOwnProperty.call(state.points, id)) return null
        const pt = { x: Number(ev.x) || 0, y: Number(ev.y) || 0 }
        state.points[id] = pt
        const st = state.starts[id]
        if (st) {
            const d = Math.hypot(pt.x - st.x, pt.y - st.y)
            if (d > state.maxMove) state.maxMove = d
        }
        const count = keysCount(state.points)
        if (!state.fired && count === 3 && state.peakFingers === 3 && state.startCenter) {
            const cur = centroid(state.points)
            const dx = cur.x - state.startCenter.x
            const dy = cur.y - state.startCenter.y
            if (Math.hypot(dx, dy) >= swipeThreshold) {
                state.fired = true
                if (Math.abs(dx) >= Math.abs(dy)) {
                    return dx < 0 ? "column-right" : "column-left"
                }
                return dy < 0 ? "workspace-down" : "workspace-up"
            }
        }
        return null
    }

    if (ev.type === "up") {
        delete state.points[id]
        const remaining = keysCount(state.points)
        let action = null
        if (remaining === 0) {
            const elapsed = (Number(ev.timeMs) || 0) - state.startTime
            if (!state.fired && state.maxMove <= tapMaxMove && elapsed >= 0 && elapsed <= tapMaxMs) {
                if (state.peakFingers === 3) action = "three-finger-tap"
                else if (state.peakFingers === 4) action = "four-finger-tap"
            }
            reset(state)
        }
        return action
    }

    return null
}

if (typeof module !== "undefined") {
    module.exports = { createState, feed, reset }
}

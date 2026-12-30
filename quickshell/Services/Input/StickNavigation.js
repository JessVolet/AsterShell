// Convert normalized left-stick axes (-1..1) to a cardinal direction.
// Positive Y means up. The previous direction is returned through a small
// hysteresis band so noisy readings do not rapidly switch directions.
function cardinalDirection(x, y, previousDirection = null, deadZone = 0.25, hysteresis = 0.08) {
    const axis = value => {
        const number = Number(value)
        if (!Number.isFinite(number)) return 0
        return Math.max(-1, Math.min(1, number))
    }
    const threshold = (value, fallback) => {
        const number = Number(value)
        return Number.isFinite(number) ? Math.max(0, Math.min(1, number)) : fallback
    }

    x = axis(x)
    y = axis(y)
    deadZone = threshold(deadZone, 0.25)
    hysteresis = Math.min(threshold(hysteresis, 0.08), 1 - deadZone)

    const magnitude = Math.hypot(x, y)
    if (magnitude <= deadZone) return null

    const candidate = Math.abs(x) >= Math.abs(y)
        ? (x >= 0 ? "right" : "left")
        : (y >= 0 ? "up" : "down")
    const score = direction => {
        if (direction === "right") return x
        if (direction === "left") return -x
        if (direction === "up") return y
        if (direction === "down") return -y
        return -Infinity
    }

    const previousScore = score(previousDirection)
    if (previousScore > deadZone) {
        if (candidate === previousDirection || score(candidate) <= previousScore + hysteresis)
            return previousDirection
        return candidate
    }

    return score(candidate) >= deadZone + hysteresis ? candidate : null
}

if (typeof module !== "undefined") module.exports = {cardinalDirection}

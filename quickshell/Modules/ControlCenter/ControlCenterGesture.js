.pragma library

function progress(dx, dy) {
    // Only motion into the screen from the top-right corner counts.
    const inward = Math.max(0, -dx) + Math.max(0, dy)
    return Math.min(1, inward / Math.SQRT2 / 220)
}
function shouldOpen(value, distance, elapsedMs) {
    return value > 0.35 || (distance >= 40 && distance / Math.max(1, elapsedMs) >= 0.8 && value > 0.08)
}

// Screen transitions share the frame's motion duration.
function duration(kind,base,reduced) {
    if (reduced) return 1
    const factor=kind === "page" ? 0.8 : kind === "fade" ? 0.65 : 1
    return Math.max(1,Math.round((Number(base) || 250)*factor))
}
function screenScale(progress,reduced) {
    return reduced ? 1 : 0.975 + 0.025*Math.max(0,Math.min(1,progress))
}
function pageShift(direction,extent,reduced) {
    return reduced ? 0 : Math.sign(direction)*Math.min(100,Math.max(0,extent)*0.12)
}
function spatialDuration(base,reduced) {
    return reduced ? 1 : Math.max(1,Number(base) || 230)
}
function effectDuration(base,reduced) {
    return reduced ? 1 : Math.max(1,Number(base) || 150)
}
if (typeof module !== "undefined") module.exports = {duration,screenScale,pageShift,spatialDuration,effectDuration}

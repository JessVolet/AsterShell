// All dimensions are Qt logical pixels. Device pixel ratio is handled by renderers.
function scale(width,height,percent) {
    if (!(width>0 && height>0)) return 1
    const requested=Math.max(80,Math.min(140,Number(percent) || 100))/100
    return Math.max(0.01,Math.min(Math.min(width/1280,height/720)*requested,width/1024,height/600))
}
function effectivePercent(width,height,percent) {
    if (!(width>0 && height>0)) return 100
    return Math.round(100*scale(width,height,percent)/Math.min(width/1280,height/720))
}
if (typeof module !== "undefined") module.exports = {scale,effectivePercent}

// Shared visual scale for shell components.
var tokens = {
    shape: { control: 12, small: 12, medium: 20, large: 28, extraLarge: 40, full: 999 },
    space: { hair: 2, xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32 },
    density: 0,
    type: { tiny: 10, small: 12, label: 14, body: 16, title: 20, headline: 28, display: 40, displayLarge: 57 },
    motion: {
        fast: 120, normal: 200, slow: 320,
        effects: [0.2, 0, 0, 1, 1, 1],
        spatial: [0.05, 0.7, 0.1, 1, 1, 1],
        springs: {
            spatial: { stiffness: 240, damping: 24, mass: 1 },
            effects: { stiffness: 260, damping: 33, mass: 1 }
        },
        pressedScale: 0.96, focusedScale: 1.03
    },
    wave: { amplitude: 2.5, wavelength: 18, thumbGap: 5, periodMs: 1600 }
}
function luminance(c) {
    if (typeof c === "string") {
        const hex=c.replace("#","")
        c={r:parseInt(hex.slice(0,2),16)/255,g:parseInt(hex.slice(2,4),16)/255,b:parseInt(hex.slice(4,6),16)/255}
    }
    function linear(v) { return v <= 0.04045 ? v/12.92 : Math.pow((v+0.055)/1.055,2.4) }
    return 0.2126*linear(c.r)+0.7152*linear(c.g)+0.0722*linear(c.b)
}
function contrast(a,b) {
    const x=luminance(a), y=luminance(b)
    return (Math.max(x,y)+0.05)/(Math.min(x,y)+0.05)
}
function foreground(background, candidates) {
    let best=candidates[0]
    for (const color of candidates)
        if (contrast(background,color)>contrast(background,best)) best=color
    return best
}

if (typeof module !== "undefined") module.exports = {tokens,luminance,contrast,foreground};

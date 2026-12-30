// Dconsole accepts unsigned 16-bit motor levels and milliseconds.
function profile(kind, intensity) {
    const level=Math.max(0,Math.min(100,Number(intensity) || 0))/100
    const shapes={focus:[0,7000,12],confirm:[24000,10000,35],limit:[5000,9000,22]}
    const shape=shapes[kind]
    if (!shape || !level) return null
    return {strong:Math.round(shape[0]*level),weak:Math.round(shape[1]*level),duration_ms:shape[2],use_rumble_values:true}
}
if (typeof module !== "undefined") module.exports={profile}

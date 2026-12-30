
// A hint describes the input currently available in the active view.
function normalize(hints) {
    return (hints || []).map(function(h) {
        if (typeof h === "string") {
            const parts=h.split(/\s{2,}/)
            return {key:parts.length > 1 ? parts[0] : "",label:parts.length > 1 ? parts.slice(1).join(" ") : h,priority:1}
        }
        return {key:String(h.key || ""),label:String(h.label || ""),
            priority:h.priority === undefined ? 1 : h.priority}
    }).filter(function(h) { return !!h.key || !!h.label })
}

// Keep higher-priority hints when the frame has limited horizontal space.
function fit(hints, maxWidth, measure, gap) {
    const result=normalize(hints)
    function width(h) { return measure(h.key,true)+measure(h.label,false)+(h.key && h.label ? 5 : 0) }
    function total() { return result.reduce(function(n,h) { return n+width(h) },0)+Math.max(0,result.length-1)*gap }
    while (result.length > 1 && total() > maxWidth) {
        let worst=0
        for (let i=1;i<result.length;i++)
            if (result[i].priority < result[worst].priority) worst=i
        result.splice(worst,1)
    }
    return result
}
if (typeof module !== "undefined") module.exports={normalize,fit}

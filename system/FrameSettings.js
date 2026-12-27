// Values use logical pixels, except opacity (%) and duration (ms).
var defaults = {
    tabWidth:520, panelWidth:588, notchRadius:28, frameRadius:40,
    glassOpacity:82, blurRadius:32, motionMs:250, islandWidget:"none"
};
var limits = {
    tabWidth:[320,560], panelWidth:[568,760], notchRadius:[12,40],
    frameRadius:[16,56], glassOpacity:[60,100], blurRadius:[0,64], motionMs:[80,650]
};
function normalize(values) {
    var result = {};
    Object.keys(defaults).forEach(function(key) {
        if (key === "islandWidget") {
            result[key] = values && values[key] === "media" ? "media" : "none";
            return;
        }
        var n = values && typeof values[key] === "number" && isFinite(values[key])
            ? values[key] : defaults[key];
        result[key] = Math.max(limits[key][0], Math.min(limits[key][1], Math.round(n)));
    });
    return result;
}
function set(values,key,value) {
    if (!Object.prototype.hasOwnProperty.call(defaults,key)) return normalize(values);
    var next = Object.assign({},values); next[key] = value; return normalize(next);
}
if (typeof module !== "undefined") module.exports = {defaults,limits,normalize,set};

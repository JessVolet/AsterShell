// Values use logical pixels, except opacity (%) and duration (ms).
var defaults = {
    tabWidth:520, panelWidth:588, notchRadius:28, frameRadius:40,
    glassOpacity:0, blurRadius:0, motionMs:250, islandWidget:"none",
    frameMaterial:"glass", tileMaterial:"solid", tileOpacity:88, cardBackgroundEnabled:true, cardXray:true, tileXray:false,
    frameOpacity:100, frameBlurRadius:0, tileBlurRadius:16, frameSurfaceTone:"default",
    frameTone:"default", cardTone:"default", elementTones:{}, elementMaterials:{}
};
var limits = {
    tabWidth:[320,560], panelWidth:[568,760], notchRadius:[12,40],
    frameRadius:[16,56], glassOpacity:[0,100], blurRadius:[0,64], motionMs:[80,650], tileOpacity:[0,100],
    frameOpacity:[0,100], frameBlurRadius:[0,64], tileBlurRadius:[0,64]
};
var tones = ["default","surface","surface_container","primary_container","secondary_container","tertiary_container"];
function normalize(values) {
    var result = {};
    Object.keys(defaults).forEach(function(key) {
        if (key === "elementMaterials") {
            var materials = {};
            var input = values && values.elementMaterials;
            if (input && typeof input === "object") Object.keys(input).forEach(function(type) {
                var item = input[type];
                if (!/^[a-z][a-z0-9_-]{0,63}$/.test(type) || type === "constructor" || !item) return;
                var m = {};
                if (item.material === "solid" || item.material === "glass") m.material = item.material;
                if (typeof item.xray === "boolean") m.xray = item.xray;
                if (typeof item.opacity === "number" && isFinite(item.opacity))
                    m.opacity = Math.max(0, Math.min(100, Math.round(item.opacity)));
                if (typeof item.blurRadius === "number" && isFinite(item.blurRadius))
                    m.blurRadius = Math.max(0, Math.min(64, Math.round(item.blurRadius)));
                if (Object.keys(m).length) materials[type] = m;
            });
            result[key] = materials;
            return;
        }
        if (key === "elementTones") {
            var selected = {};
            if (values && values.elementTones && typeof values.elementTones === "object")
                Object.keys(values.elementTones).forEach(function(type) {
                    var role = values.elementTones[type];
                    if (/^[a-z][a-z0-9_-]{0,63}$/.test(type) && type !== "constructor" &&
                            tones.indexOf(role) > 0) selected[type] = role;
                });
            result[key] = selected;
            return;
        }
        if (key === "frameTone" || key === "cardTone" || key === "frameSurfaceTone") {
            result[key] = values && tones.indexOf(values[key]) >= 0 ? values[key] : defaults[key];
            return;
        }
        if (key === "cardBackgroundEnabled" || key === "cardXray" || key === "tileXray") {
            result[key] = values && typeof values[key] === "boolean" ? values[key] : defaults[key];
            return;
        }
        if (key === "frameMaterial" || key === "tileMaterial") {
            result[key] = values && (values[key] === "glass" || values[key] === "solid")
                ? values[key] : defaults[key];
            return;
        }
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
function swapMaterials(values) {
    var next = normalize(values), frame = next.frameMaterial;
    next.frameMaterial = next.tileMaterial;
    next.tileMaterial = frame;
    return next;
}
if (typeof module !== "undefined") module.exports = {defaults,limits,tones,normalize,set,swapMaterials};

// Resolve surface roles from the active theme in both the shell and preview.
function tone(theme, role, fallback) {
    return role && role !== "default" && theme.colors[role] !== undefined
        ? theme.colors[role] : fallback;
}
// Persisted frameTone/cardTone predate the three-layer terminology.
function panel(theme, settings) {
    return tone(theme, settings.frameTone, theme.colors.surface);
}
function frame(theme, settings) {
    return tone(theme, settings.frameSurfaceTone, theme.colors.surface);
}
function element(theme, settings, element) {
    const custom = (element.style || {}).background;
    if (/^#[0-9a-fA-F]{6}$/.test(custom || "")) return custom;
    const tones = settings.elementTones || {};
    const override = tones[element.type] || (element.parentType && tones[element.parentType]);
    return tone(theme, override || settings.cardTone,
        tone(theme, element.defaultTone, element.type === "library"
            ? theme.featureSurface : theme.colors.surface_container_low));
}
// Per-instance style overrides the defaults for the grid.
function elementMaterial(settings, element) {
    const overrides = settings.elementMaterials || {};
    const style = Object.assign({}, overrides[element.parentType] || {},
        overrides[element.type] || {}, element.style || {});
    const material = style.material === "solid" || style.material === "glass"
        ? style.material : settings.tileMaterial;
    function bounded(value, fallback, max) {
        return typeof value === "number" && isFinite(value)
            ? Math.max(0, Math.min(max, Math.round(value))) : fallback;
    }
    return {
        material: material === "glass" ? "glass" : "solid",
        xray: typeof style.xray === "boolean" ? style.xray : settings.tileXray === true,
        opacity: bounded(style.opacity, settings.tileOpacity === undefined ? 88 : settings.tileOpacity, 100),
        blur: bounded(style.blurRadius, settings.tileBlurRadius === undefined ? 16 : settings.tileBlurRadius, 64)
    };
}
if (typeof module !== "undefined") module.exports = {tone,panel,frame,element,elementMaterial};

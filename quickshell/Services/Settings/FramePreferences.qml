import QtQuick
import "../FrameSettings.js" as Settings

QtObject {
    id: prefs
    property var values: Settings.normalize(null)
    function load(json) {
        try {
            const saved = JSON.parse(json || "{}")
            // Upgrade the former default while preserving other chosen widths.
            if ((!saved.version && saved.tabWidth === 380) ||
                    (saved.version === 2 && saved.tabWidth === 460)) saved.tabWidth = Settings.defaults.tabWidth
            // Earlier versions applied Frame opacity to the artwork itself.
            // Start the separated surfaces with the wallpaper visible in CardInicio.
            if (saved.version !== 4) {
                for (const key of ["frameOpacity","frameBlurRadius","cardBackgroundEnabled",
                                   "frameMaterial","cardXray","glassOpacity","blurRadius"])
                    saved[key] = Settings.defaults[key]
            }
            values = Settings.normalize(saved)
        }
        catch (error) { values = Settings.normalize(null) }
    }
    function setValue(key,value) { values = Settings.set(values,key,value) }
    function swapMaterials() { values = Settings.swapMaterials(values) }
    function setElementTone(type,role) {
        let next = Object.assign({},values.elementTones)
        if (role === "default") delete next[type]
        else next[type] = role
        setValue("elementTones",next)
    }
    function setElementMaterial(type, material) {
        let next = Object.assign({},values.elementMaterials)
        if (!material) delete next[type]
        else next[type] = material
        setValue("elementMaterials",next)
    }
    function resetSurfaces() {
        let next = Object.assign({},values)
        for (const key of ["frameMaterial","tileMaterial","cardBackgroundEnabled","cardXray","tileXray","glassOpacity","blurRadius","tileOpacity","frameRadius","frameSurfaceTone",
                           "frameOpacity","frameBlurRadius","tileBlurRadius","frameTone","cardTone","elementTones","elementMaterials"])
            next = Settings.set(next,key,Settings.defaults[key])
        values = next
    }
    function reset() { values = Settings.normalize(null) }
}

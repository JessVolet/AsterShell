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
            values = Settings.normalize(saved)
        }
        catch (error) { values = Settings.normalize(null) }
    }
    function setValue(key,value) { values = Settings.set(values,key,value) }
    function reset() { values = Settings.normalize(null) }
}

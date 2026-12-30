import QtQuick
import "../../Widgets"

// Settings pages are loaded dynamically. Resolve the owning center through the
// visual tree so every row uses the same material preferences and wallpaper.
SurfaceCard {
    id: surface
    required property var ownerTheme
    readonly property var materials: {
        let ancestor=surface.parent
        while (ancestor) {
            if (ancestor.settingsCardMaterials) return ancestor.settingsCardMaterials
            ancestor=ancestor.parent
        }
        return null
    }
    anchors.fill: parent
    theme: ownerTheme
    settings: materials ? materials.settings : ({})
    xrayBackdrop: materials ? materials.xrayBackdrop : null
    surfaceBackdrop: materials ? materials.surfaceBackdrop : null
    cornerRadius: 16
    element: ({type:"settings-row",parentType:"system-center",defaultTone:"surface_container_high"})
}

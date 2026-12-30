pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../../Services/FrameSettings.js" as Settings
import "../../Services/ElementRegistry.js" as Registry
import "../../Services/AppSurfaces.js" as AppSurfaces
import "../../Services/CustomElements.js" as Custom
import "../../Services/SurfaceColors.js" as Surfaces

Item {
    id: page
    required property var theme
    required property var preferences
    property url wallpaperUrl
    property Item wallpaperSource
    property bool wallpaperAvailable: false
    property url previewWallpaperUrl
    property var selectedElement: ({type:"notes",label:"Notas"})
    readonly property var elementTypes: Registry.builtins().concat(AppSurfaces.builtins(), Custom.elements || [])
    signal backRequested()

    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        contentWidth: width
        contentHeight: body.implicitHeight+24
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            width: scroll.width
            spacing: 12
            ActionChip {
                theme: page.theme; label: "Apariencia"; icon: "back"
                onTriggered: page.backRequested()
            }
            Text {
                width: parent.width
                text: "Superficies y vidrio"
                color: page.theme.colors.on_surface
                font.pixelSize: 30; font.weight: Font.Bold
            }
            Text {
                width: parent.width
                text: "La vista previa se actualiza mientras ajustas los materiales."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 16; wrapMode: Text.WordWrap
            }
            SurfacePreview {
                id: surfacePreview
                width: parent.width
                theme: page.theme
                settings: page.preferences.values
                wallpaperUrl: page.wallpaperUrl
                wallpaperSource: page.wallpaperSource
                wallpaperAvailable: page.wallpaperAvailable
                previewWallpaperUrl: page.previewWallpaperUrl
                selectedElement: page.selectedElement
            }
            Text {
                width: parent.width
                visible: !page.wallpaperAvailable
                text: surfacePreview.fallbackReady
                    ? "Vista previa con el arte del juego enfocado."
                    : "No hay wallpaper cargado. Elige uno en Apariencia para ver Xray sobre la imagen."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15; wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width; text: "Frame"
                color: page.theme.colors.on_surface
                font.pixelSize: 22; font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: "Color alrededor de CardInicio. Su opacidad y desenfoque afectan únicamente al Frame."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15; wrapMode: Text.WordWrap
            }
            SurfaceTonePicker {
                width: parent.width
                theme: page.theme
                value: page.preferences.values.frameSurfaceTone || "default"
                defaultColor: page.theme.colors.surface
                onSelected: function(role) { page.preferences.setValue("frameSurfaceTone",role) }
            }
            Repeater {
                model: [
                    {key:"frameOpacity",label:"Opacidad del color del Frame",unit:"%"},
                    {key:"frameBlurRadius",label:"Desenfoque del Frame",unit:"px"}
                ]
                delegate: Column {
                    id: frameRow
                    required property var modelData
                    width: body.width
                    readonly property real low: Settings.limits[modelData.key][0]
                    readonly property real high: Settings.limits[modelData.key][1]
                    readonly property real current: page.preferences.values[modelData.key]
                    Text {
                        text: frameRow.modelData.label + "  ·  " + frameRow.current + " " + frameRow.modelData.unit
                        color: page.theme.colors.on_surface; font.pixelSize: 16
                    }
                    TouchSlider {
                        width: parent.width; theme: page.theme
                        value: (frameRow.current-frameRow.low)/(frameRow.high-frameRow.low)
                        Accessible.name: frameRow.modelData.label
                        onChanged: function(value) {
                            page.preferences.setValue(frameRow.modelData.key,Math.round(frameRow.low+value*(frameRow.high-frameRow.low)))
                        }
                    }
                }
            }
            Text {
                visible: GraphicsInfo.api === GraphicsInfo.Software
                width: parent.width
                text: "El renderizador de software no admite desenfoque GPU."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15; wrapMode: Text.WordWrap
            }
            Rectangle { width: parent.width; height: 1; color: page.theme.colors.outline_variant }
            SettingToggle {
                theme: page.theme
                label: "Fondo de CardInicio"
                description: "Desactivado deja ver el Frame sin añadir vidrio ni color al panel."
                checked: page.preferences.values.cardBackgroundEnabled
                onToggled: function(checked) { page.preferences.setValue("cardBackgroundEnabled",checked) }
            }
            SurfaceControl {
                width: parent.width
                visible: page.preferences.values.cardBackgroundEnabled
                theme: page.theme; preferences: page.preferences
                title: "CardInicio"
                description: "Panel de la cuadrícula. Xray muestra el wallpaper; su color, opacidad y desenfoque se ajustan por separado."
                toneKey: "frameTone"; materialKey: "frameMaterial"; xrayKey: "cardXray"
                defaultColor: page.theme.colors.surface
                sliders: [
                    {key:"glassOpacity",label:"Opacidad de la card",unit:"%",glassOnly:true},
                    {key:"blurRadius",label:"Desenfoque de CardInicio",unit:"px",glassOnly:true},
                    {key:"frameRadius",label:"Radio de la card",unit:"px"}
                ]
            }
            Rectangle { width: parent.width; height: 1; color: page.theme.colors.outline_variant }
            SurfaceControl {
                width: parent.width
                theme: page.theme; preferences: page.preferences
                title: "Elementos"
                description: "Tarjetas de la cuadrícula. Con Vidrio y Xray pueden mostrar el wallpaper a través de CardInicio. Baja la opacidad para verlo mejor."
                toneKey: "cardTone"; materialKey: "tileMaterial"; xrayKey: "tileXray"
                defaultColor: page.theme.colors.surface_container_low
                sliders: [
                    {key:"tileOpacity",label:"Opacidad de elementos",unit:"%",glassOnly:true},
                    {key:"tileBlurRadius",label:"Desenfoque de elementos",unit:"px",glassOnly:true}
                ]
            }
            Text {
                width: parent.width; text: "Fondo por tipo de elemento y tarjeta"
                color: page.theme.colors.on_surface
                font.pixelSize: 20; font.weight: Font.DemiBold
            }
            Flow {
                width: parent.width; spacing: 6
                Repeater {
                    model: page.elementTypes
                    delegate: ActionChip {
                        required property var modelData
                        theme: page.theme; label: modelData.label
                        checked: page.selectedElement.type === modelData.type
                        onTriggered: page.selectedElement = modelData
                    }
                }
            }
            SurfaceTonePicker {
                width: parent.width
                theme: page.theme
                value: (page.preferences.values.elementTones || {})[page.selectedElement.type] || "default"
                defaultColor: Surfaces.element(page.theme,Object.assign({},page.preferences.values,{elementTones:{}}),page.selectedElement)
                onSelected: function(role) { page.preferences.setElementTone(page.selectedElement.type,role) }
            }
            Column {
                id: individual
                width: parent.width
                spacing: 8
                readonly property var overrides: page.preferences.values.elementMaterials || ({})
                readonly property var current: Surfaces.elementMaterial(page.preferences.values,page.selectedElement)
                function change(key,value) {
                    const m=current
                    const next={material:m.material,xray:m.xray,opacity:m.opacity,blurRadius:m.blur}
                    next[key]=value
                    page.preferences.setElementMaterial(page.selectedElement.type,next)
                }
                Text {
                    text: "Material de " + page.selectedElement.label
                    color: page.theme.colors.on_surface; font.pixelSize: 18; font.weight: Font.DemiBold
                }
                Row {
                    width: parent.width; spacing: 8
                    Repeater {
                        model: [{id:"solid",label:"Sólido"},{id:"glass",label:"Vidrio"}]
                        delegate: MaterialChoice {
                            required property var modelData
                            width: Math.max(1,(individual.width-8)/2)
                            theme: page.theme; label: modelData.label; glass: modelData.id === "glass"
                            selected: individual.current.material === modelData.id
                            onChosen: individual.change("material",modelData.id)
                        }
                    }
                }
                ActionChip {
                    visible: individual.current.material === "glass"
                    theme: page.theme; label: "Xray · mostrar wallpaper"
                    checked: individual.current.xray
                    onTriggered: individual.change("xray",!individual.current.xray)
                }
                Repeater {
                    model: [{key:"opacity",label:"Opacidad",max:100,unit:"%"},
                            {key:"blur",label:"Desenfoque",max:64,unit:"px"}]
                    delegate: Column {
                        id: sliderRow
                        required property var modelData
                        width: individual.width
                        visible: individual.current.material === "glass"
                        Text {
                            text: sliderRow.modelData.label + " · " + individual.current[sliderRow.modelData.key] + " " + sliderRow.modelData.unit
                            color: page.theme.colors.on_surface
                        }
                        TouchSlider {
                            width: parent.width; theme: page.theme
                            value: individual.current[sliderRow.modelData.key]/sliderRow.modelData.max
                            onChanged: function(value) {
                                individual.change(sliderRow.modelData.key === "blur" ? "blurRadius" : "opacity",
                                                  Math.round(value*sliderRow.modelData.max))
                            }
                        }
                    }
                }
                ActionChip {
                    theme: page.theme; label: "Restaurar material heredado"
                    enabled: !!individual.overrides[page.selectedElement.type]
                    onTriggered: page.preferences.setElementMaterial(page.selectedElement.type,null)
                }
            }
            Text {
                width: parent.width
                text: "Con vidrio al 100%, la superficie cubre la capa inferior."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15; wrapMode: Text.WordWrap
            }
            SettingAction {
                theme: page.theme
                label: "Isla y movimiento"
                description: "Dimensiones, contenido y duración de las transiciones"
                trailing: advanced.open ? "⌃" : "›"
                onTriggered: advanced.open = !advanced.open
            }
            Column {
                id: advanced
                property bool open: false
                width: parent.width; spacing: 8; visible: open
                Row {
                    spacing: 8
                    ActionChip {
                        theme: page.theme; label: "Isla sin widget"
                        checked: page.preferences.values.islandWidget === "none"
                        onTriggered: page.preferences.setValue("islandWidget","none")
                    }
                    ActionChip {
                        theme: page.theme; label: "Música"
                        checked: page.preferences.values.islandWidget === "media"
                        onTriggered: page.preferences.setValue("islandWidget","media")
                    }
                }
                Repeater {
                    model: [
                        {key:"tabWidth",label:"Ancho de isla",unit:"px"},
                        {key:"panelWidth",label:"Ancho del panel",unit:"px"},
                        {key:"notchRadius",label:"Radio de muesca",unit:"px"},
                        {key:"motionMs",label:"Duración del movimiento",unit:"ms"}
                    ]
                    delegate: Column {
                        id: setting
                        required property var modelData
                        width: advanced.width
                        readonly property real low: Settings.limits[modelData.key][0]
                        readonly property real high: Settings.limits[modelData.key][1]
                        readonly property real current: page.preferences.values[modelData.key]
                        Text {
                            text: setting.modelData.label + "  ·  " + setting.current + " " + setting.modelData.unit
                            color: page.theme.colors.on_surface; font.pixelSize: 16
                        }
                        TouchSlider {
                            width: parent.width; theme: page.theme
                            value: (setting.current-setting.low)/(setting.high-setting.low)
                            Accessible.name: setting.modelData.label
                            onChanged: function(value) {
                                page.preferences.setValue(setting.modelData.key,Math.round(setting.low+value*(setting.high-setting.low)))
                            }
                        }
                    }
                }
            }
            ActionChip {
                theme: page.theme; label: "Restaurar superficies"
                onTriggered: page.preferences.resetSurfaces()
            }
        }
    }
}

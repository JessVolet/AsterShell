pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../../Services/SurfaceColors.js" as Surfaces
import "../../Services/DesignTokens.js" as Design

Item {
    id: preview
    required property var theme
    required property var settings
    property url wallpaperUrl
    property Item wallpaperSource
    property bool wallpaperAvailable: false
    property url previewWallpaperUrl
    readonly property bool fallbackReady: previewBase.focusReady
    property var selectedElement: ({type:"notes",label:"Notas"})
    implicitHeight: Math.min(360, width*0.55)
    clip: true

    // Draw the same frame at a fixed logical size. Scale the whole scene
    // uniformly so its proportions match the shell.
    Item {
        id: scene
        width: 800; height: 440
        anchors.centerIn: parent
        scale: Math.min(preview.width/width,preview.height/height)
        Item {
            id: sceneBackdrop
            anchors.fill: parent
            WallpaperLayer {
                id: previewBase
                anchors.fill: parent
                baseColor: preview.theme.canvasColor
                baseUrl: preview.wallpaperUrl
                focusUrl: preview.previewWallpaperUrl
                focused: !preview.wallpaperAvailable
                reduceMotion: true
            }
            FrameSurface {
                anchors.fill: parent
                theme: preview.theme
                settings: preview.settings
                wallpaper: previewBase.rawSource
                headerRight: 235
            }
            CardBackdrop {
                anchors.fill: parent
                theme: preview.theme
                settings: preview.settings
                backdrop: preview.settings.cardXray ? previewBase.rawSource : previewBase
                backdropReady: true
                headerRight: 235
            }
            CardOutline {
                anchors.fill: parent
                theme: preview.theme
                settings: preview.settings
                headerRight: 235
            }
        }
        Text {
            x: 32; y: 98; text: "Inicio"
            color: preview.theme.colors.on_surface
            font.pixelSize: 23; font.weight: Font.Bold
        }
        Repeater {
            model: [
                {x:28,y:148,w:306,h:96,label:"Biblioteca",icon:"controller",feature:true},
                {x:344,y:148,w:204,h:96,label:"Audio",icon:"audio"},
                {x:558,y:148,w:214,h:96,label:"Ajustes",icon:"settings"},
                {x:28,y:254,w:246,h:96,label:"Recientes",icon:"recent"},
                {x:284,y:254,w:244,h:96,label:"Notas",icon:"notes",selectedExample:true},
                {x:538,y:254,w:234,h:96,label:"Red",icon:"connections"}
            ]
            delegate: Item {
                id: exampleTile
                required property var modelData
                x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
                readonly property var example: modelData.selectedExample ? preview.selectedElement :
                    {type:modelData.feature ? "library" : modelData.icon}
                readonly property color base: Surfaces.element(preview.theme,preview.settings,example)
                readonly property color ink: (preview.settings.cardTone && preview.settings.cardTone !== "default") ||
                    !!((preview.settings.elementTones || {})[example.type])
                    ? Design.foreground(base,["#000000","#ffffff"])
                    : example.type === "library" ? preview.theme.featureText : preview.theme.colors.on_surface
                SurfaceCard {
                    anchors.fill: parent
                    theme: preview.theme
                    settings: preview.settings
                    element: exampleTile.example
                    cornerRadius: 18
                    xrayBackdrop: previewBase
                    surfaceBackdrop: sceneBackdrop
                }
                Glyph {
                    x: 14; y: 12; width: 22; height: 22
                    name: exampleTile.modelData.selectedExample ? "grid" : exampleTile.modelData.icon
                    tint: exampleTile.ink
                }
                Text {
                    x: 14; y: 40; text: exampleTile.modelData.selectedExample ? preview.selectedElement.label : exampleTile.modelData.label
                    color: exampleTile.ink
                    font.pixelSize: 19; font.weight: Font.DemiBold
                }
            }
        }
    }
}

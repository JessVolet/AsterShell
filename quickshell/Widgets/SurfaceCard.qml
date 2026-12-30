pragma ComponentBehavior: Bound
import QtQuick
import "../Services/SurfaceColors.js" as Surfaces

// Shared material for home elements and cards inside hosted applications.
Item {
    id: card
    required property var theme
    property var settings: ({})
    property var element: ({type: "notes"})
    property Item xrayBackdrop
    property Item surfaceBackdrop
    property real cornerRadius: 22
    property bool outlined: false
    readonly property var material: Surfaces.elementMaterial(settings, element)
    readonly property color baseColor: Surfaces.element(theme, settings, element)

    Rectangle {
        id: surface
        anchors.fill: parent
        radius: card.cornerRadius
        color: "transparent"
        Loader {
            anchors.fill: parent
            active: card.material.material === "glass" && card.material.xray && !!card.xrayBackdrop
            sourceComponent: Component {
                Item {
                    Loader {
                        anchors.fill: parent
                        active: GraphicsInfo.api === GraphicsInfo.Software
                        sourceComponent: Component {
                            WallpaperSlice {
                                sourceLayer: card.xrayBackdrop
                                tile: surface
                                cornerRadius: card.cornerRadius
                            }
                        }
                    }
                    Loader {
                        anchors.fill: parent
                        active: GraphicsInfo.api !== GraphicsInfo.Software
                        sourceComponent: Component {
                            WallpaperSliceGpu {
                                sourceLayer: card.xrayBackdrop
                                tile: surface
                                cornerRadius: card.cornerRadius
                                blurRadius: card.material.blur
                            }
                        }
                    }
                }
            }
        }
        Loader {
            anchors.fill: parent
            active: card.material.material === "glass" && !card.material.xray &&
                card.material.blur > 0 && !!card.surfaceBackdrop &&
                GraphicsInfo.api !== GraphicsInfo.Software
            sourceComponent: Component {
                FrostedElement {
                    backdrop: card.surfaceBackdrop
                    tile: surface
                    cornerRadius: card.cornerRadius
                    blurRadius: card.material.blur
                }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: card.cornerRadius
            color: card.material.material === "glass"
                ? Qt.alpha(card.baseColor, card.material.opacity/100) : card.baseColor
            Behavior on color { ColorAnimation { duration: 160 } }
        }
        Rectangle {
            anchors.fill: parent
            radius: card.cornerRadius
            color: "transparent"
            border.width: card.outlined ? 1 : 0
            border.color: Qt.alpha(card.theme.colors.outline_variant, 0.65)
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import "."
import "../../../Widgets"
import "../../../Services/CardLayout.js" as Layout

ElementContent {
    id: card
    readonly property string glyph: ["software","applications","application"].includes(element.type) ? "system.apps" : element.type === "layout" ? "grid" :
        element.type === "game" ? "library" : element.type
    readonly property string label: options.title || ({
        software:"Centro de software",library:"Biblioteca",settings:"Ajustes",recent:"Recientes",connections:"Conexiones",
        audio:"Audio",notes:"Notas",layout:"Diseño",game:"Juego",applications:"Aplicaciones",application:"Aplicación"
    })[element.type] || element.type
    readonly property string subtitle: options.subtitle || ({
        software:card.services && card.services.software ? (card.services.software.busy ? "Operación en curso" : card.services.software.updateCount >= 0 ? card.services.software.updateCount+" actualizaciones" : "Instalar y actualizar apps") : "Instalar y actualizar apps",
        library:"Tus juegos y aplicaciones",settings:"Preferencias de la shell",
        recent:"Actividad reciente",connections:"Red y Bluetooth",audio:"Salida de sonido",
        notes:"Notas rápidas",layout:"Tema y cuadrícula",game:"Abrir juego",
        applications:"Abrir launcher",application:"Abrir aplicación"
    })[element.type] || ""
    readonly property bool hero: element.type === "library" && width >= 280 && height >= 140
    readonly property var geometry: Layout.layout(width,height,hero,false)
    readonly property real pad: geometry.pad
    readonly property bool tiny: geometry.tiny
    readonly property url libraryCollageUrl: services ? services.libraryCollageUrl : ""
    Rectangle {
        visible: card.hero
        x: card.pad; y: titleLabel.y+titleLabel.height+6
        width: 42; height: 3; radius: 2; color: card.accent
    }
    FoldArtwork {
        visible: card.hero && !card.options.iconUrl && !libraryArtwork.hasArt
        width: Math.min(260,card.width*0.45); height: width*0.9375
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 12
        theme: card.theme
    }
    LibraryArtwork {
        id: libraryArtwork
        anchors.fill: parent
        visible: card.hero && card.libraryCollageUrl.toString() !== ""
        source: card.libraryCollageUrl
        cornerRadius: card.cornerRadius
        renderScale: card.renderScale
    }
    Image {
        id: customIcon
        visible: status === Image.Ready && (card.geometry.showIcon || card.geometry.inline || card.tiny)
        source: card.options.iconUrl || ""
        x: card.tiny ? (card.width-width)/2 : card.pad
        y: card.tiny ? (card.height-height)/2 : card.pad
        width: card.geometry.icon; height: width
        fillMode: Image.PreserveAspectFit
    }
    Glyph {
        visible: customIcon.status !== Image.Ready && (card.geometry.showIcon || card.geometry.inline || card.tiny)
        name: card.glyph
        tint: card.foreground
        x: card.tiny ? (card.width-width)/2 : card.pad
        y: card.tiny ? (card.height-height)/2 : card.pad
        width: card.geometry.icon; height: width
    }
    Text {
        id: titleLabel
        visible: !card.tiny
        x: card.geometry.textX
        y: card.geometry.titleY
        width: Math.max(0,card.hero ? card.width*0.52-card.pad : card.geometry.textW)
        text: card.label
        color: card.foreground
        font.pixelSize: card.geometry.titleSize
        font.weight: Font.DemiBold; elide: Text.ElideRight
    }
    Text {
        x: card.geometry.textX
        visible: card.geometry.showDetail
        y: titleLabel.y+titleLabel.height+4
        width: Math.max(0,card.hero ? card.width*0.52-card.pad : card.geometry.textW)
        text: card.subtitle
        color: card.secondaryForeground
        font.pixelSize: card.geometry.detailSize
        elide: Text.ElideRight
    }
}

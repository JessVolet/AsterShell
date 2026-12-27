pragma ComponentBehavior: Bound
import QtQuick
import "."
import "../components"
import "../system/CardLayout.js" as Layout

ElementContent {
    id: card
    readonly property string glyph: element.type === "layout" ? "grid" :
        element.type === "game" ? "library" : element.type
    readonly property string label: options.title || ({
        library:"Biblioteca",settings:"Ajustes",recent:"Recientes",connections:"Conexiones",
        audio:"Audio",notes:"Notas",layout:"Diseño",game:"Juego"
    })[element.type] || element.type
    readonly property string subtitle: options.subtitle || ({
        library:"Tus juegos y aplicaciones",settings:"Preferencias de la shell",
        recent:"Actividad reciente",connections:"Red y Bluetooth",audio:"Salida de sonido",
        notes:"Notas rápidas",layout:"Tema y cuadrícula",game:"Abrir juego"
    })[element.type] || ""
    readonly property bool hero: element.type === "library" && width >= 280 && height >= 140
    readonly property var geometry: Layout.layout(width,height,hero,false)
    readonly property real pad: geometry.pad
    readonly property bool tiny: geometry.tiny
    readonly property var libraryCovers: services && services.libraryCovers ? services.libraryCovers : []
    Rectangle {
        visible: card.hero
        x: card.pad; y: titleLabel.y+titleLabel.height+6
        width: 42; height: 3; radius: 2; color: card.accent
    }
    FoldArtwork {
        visible: card.hero && !card.options.iconUrl && !card.libraryCovers.length
        width: Math.min(260,card.width*0.45); height: width*0.9375
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 12
        theme: card.theme
    }
    Rectangle {
        id: libraryMask
        anchors.fill: parent
        visible: false
        radius: card.cornerRadius
        layer.enabled: libraryArtwork.visible && libraryArtwork.hardwareMask
    }
    LibraryArtwork {
        id: libraryArtwork
        anchors.fill: parent
        visible: card.hero && card.libraryCovers.length > 0
        covers: card.hero ? card.libraryCovers : []
        surfaceColor: card.backgroundColor
        cardMask: libraryMask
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

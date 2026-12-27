pragma ComponentBehavior: Bound
import QtQuick
import "../components"

ElementContent {
    id: card
    readonly property bool wide: Number(element.w || 1) > Number(element.h || 1) && !!options.bannerUrl
    Accessible.name: options.title || "Juego"
    Accessible.role: Accessible.Button

    GameCover {
        id: banner
        anchors.fill: parent
        visible: card.wide && ready
        source: card.wide ? card.options.bannerUrl : ""
        radius: Math.min(26,Math.min(width,height)/4)
    }
    GameCover {
        id: cover
        width: banner.visible ? Math.min(76,card.height*0.58) : Math.min(card.width,card.height)
        height: width
        x: banner.visible ? 12 : (card.width-width)/2
        y: banner.visible ? card.height-height-12 : (card.height-height)/2
        source: card.options.iconUrl || ""
        radius: banner.visible ? 10 : Math.min(26,Math.min(width,height)/4)
        visible: ready
    }
    Glyph {
        visible: !cover.ready && !banner.visible
        name: "library"; tint: card.foreground
        anchors.centerIn: parent
        width: Math.max(16,Math.min(42,card.width*0.3,card.height*0.3)); height: width
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import "."
import "../../../Widgets"
import "../../../Services/CardLayout.js" as Layout

ElementContent {
    id: card
    property string heading: ""
    property string detail: ""
    property string glyph: "grid"
    property string valueText: ""
    property bool showMeter: false
    property real meter: 0
    readonly property var geometry: Layout.layout(width,height,false,showMeter,!!valueText)
    readonly property real pad: geometry.pad
    readonly property bool tiny: geometry.tiny
    Rectangle {
        visible: card.geometry.showIcon || card.geometry.inline
        x: card.pad; y: card.pad
        width: card.geometry.icon; height: width; radius: width*0.35
        color: Qt.alpha(card.accent,0.20)
        Glyph {
            anchors.centerIn: parent
            width: parent.width*0.58; height: width
            name: card.glyph
            tint: card.foreground
        }
    }
    Glyph {
        visible: card.tiny
        anchors.centerIn: parent
        width: Math.max(12,Math.min(28,card.height*0.45)); height: width
        name: card.glyph
        tint: card.foreground
    }
    Text {
        visible: !!card.options.title && card.geometry.showIcon && card.width > 160
        x: card.pad+card.geometry.icon+8; y: card.pad+4; width: Math.max(0,card.width-card.pad*2-card.geometry.icon-8)
        text: card.options.title || ""
        color: card.secondaryForeground
        font.pixelSize: 15; elide: Text.ElideRight
    }
    Column {
        visible: !card.tiny
        x: card.geometry.textX
        y: card.geometry.titleY
        width: card.geometry.textW
        spacing: 3
        Text {
            width: parent.width
            text: card.valueText || card.heading
            color: card.foreground
            font.pixelSize: card.geometry.titleSize
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            visible: card.geometry.showDetail
            text: card.detail
            color: card.secondaryForeground
            font.pixelSize: card.geometry.detailSize
            elide: Text.ElideRight
        }
    }
    Rectangle {
        visible: card.showMeter && !card.tiny && card.height >= 100
        x: card.pad; y: card.height-card.pad-4
        width: Math.max(0,card.width-2*card.pad); height: 4; radius: 2
        color: Qt.alpha(card.accent,0.20)
        Rectangle {
            width: parent.width*Math.max(0,Math.min(1,card.meter))
            height: parent.height; radius: 2; color: card.accent
        }
    }
}

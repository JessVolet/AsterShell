pragma ComponentBehavior: Bound
import QtQuick

// A passive overlay. It never takes keyboard, touch or gamepad focus.
Item {
    id: hud
    required property var theme
    property bool reduceMotion: false
    property var held: ({})
    property var entries: []
    property var previousRect: null
    property var currentRect: null
    property real cursorX: 0
    property real cursorY: 0
    property bool cursorReady: false
    property real traceOpacity: 0
    NumberAnimation {
        id: traceFade
        target: hud; property: "traceOpacity"; from: 0.8; to: 0; duration: 450
    }
    function shortName(code) {
        return ({BTN_SOUTH:"A",BTN_EAST:"B",BTN_WEST:"X",BTN_NORTH:"Y",
            BTN_TL:"L1",BTN_TR:"R1",BTN_START:"Start",BTN_DPAD_UP:"↑",
            BTN_DPAD_DOWN:"↓",BTN_DPAD_LEFT:"←",BTN_DPAD_RIGHT:"→"})[code] || code
    }
    function button(code, down) {
        if (!visible) return
        const next=Object.assign({},held)
        if (down) next[code]=true
        else delete next[code]
        held=next
    }
    function record(code, repeat, before, after) {
        if (!visible) return
        previousRect=before ? before.rect : null
        currentRect=after ? after.rect : null
        const label=after ? String(after.label || "Foco") : "Foco"
        const from=before ? String(before.label || "Foco") : "Foco"
        entries=[{key:shortName(code)+(repeat ? " · rep" : ""), from:from, to:label}].concat(entries).slice(0,5)
        if (previousRect && currentRect && !reduceMotion) traceFade.restart()
        else { traceFade.stop(); traceOpacity=0 }
        if (currentRect) {
            if (!cursorReady) {
                cursorX=currentRect.x+currentRect.width/2
                cursorY=currentRect.y+currentRect.height/2
                cursorReady=true
            }
            cursorX=currentRect.x+currentRect.width/2
            cursorY=currentRect.y+currentRect.height/2
        } else cursorReady=false
    }
    onVisibleChanged: if (!visible) {
        held=({}); entries=[]; previousRect=null; currentRect=null; cursorReady=false
    }
    Rectangle {
        id: trace
        visible: hud.traceOpacity > 0 && !!hud.previousRect && !!hud.currentRect
        readonly property real x1: hud.previousRect ? hud.previousRect.x+hud.previousRect.width/2 : 0
        readonly property real y1: hud.previousRect ? hud.previousRect.y+hud.previousRect.height/2 : 0
        readonly property real x2: hud.currentRect ? hud.currentRect.x+hud.currentRect.width/2 : 0
        readonly property real y2: hud.currentRect ? hud.currentRect.y+hud.currentRect.height/2 : 0
        x: x1; y: y1
        width: Math.hypot(x2-x1,y2-y1); height: 2
        transformOrigin: Item.Left
        rotation: Math.atan2(y2-y1,x2-x1)*180/Math.PI
        color: "#80e5ff"; opacity: hud.traceOpacity
    }
    Rectangle {
        visible: !!hud.currentRect
        x: hud.currentRect ? hud.currentRect.x : 0
        y: hud.currentRect ? hud.currentRect.y : 0
        width: hud.currentRect ? hud.currentRect.width : 0
        height: hud.currentRect ? hud.currentRect.height : 0
        radius: 12
        color: "transparent"
        border.color: "#80e5ff"
        border.width: 2
    }
    Rectangle {
        visible: hud.cursorReady
        x: hud.cursorX-6; y: hud.cursorY-6
        width: 12; height: 12; radius: 6
        color: "#80e5ff"; border.color: "#15232b"; border.width: 2
        Behavior on x { enabled: !hud.reduceMotion; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: !hud.reduceMotion; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
    Rectangle {
        id: panel
        anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.rightMargin: 22; anchors.bottomMargin: 54
        width: Math.min(330, hud.width-32)
        height: content.height+20
        radius: 14
        color: "#ed14212a"; border.color: "#6680e5ff"
        Column {
            id: content
            x: 12; y: 10; width: parent.width-24; spacing: 6
            Text { text: "Mando · desarrollo"; color: "#80e5ff"; font.pixelSize: 15; font.bold: true }
            Flow {
                width: parent.width; spacing: 4
                Repeater {
                    model: ["BTN_DPAD_UP","BTN_DPAD_LEFT","BTN_DPAD_DOWN","BTN_DPAD_RIGHT","BTN_SOUTH","BTN_EAST","BTN_WEST","BTN_NORTH","BTN_TL","BTN_TR","BTN_START"]
                    Rectangle {
                        required property string modelData
                        width: 25; height: 23; radius: 5
                        color: hud.held[modelData] ? "#80e5ff" : "#34424c"
                        Text { anchors.centerIn: parent; text: hud.shortName(parent.modelData); font.pixelSize: 11
                            color: hud.held[parent.modelData] ? "#15232b" : "#e1edf4" }
                    }
                }
            }
            Repeater {
                model: hud.entries
                Text {
                    required property var modelData
                    width: content.width
                    text: modelData.key+"  "+modelData.from+" → "+modelData.to
                    color: "#e1edf4"; font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }
        }
    }
}

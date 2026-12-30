pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../../DCommon/Widgets" as Dux
import "../../Services/GamepadFocus.js" as Pad
import "../../Services/System/ClockLogic.js" as Clock

Item {
    id: app
    required property var theme
    required property var backend
    required property var software
    required property var clockService
    property Item navigationScope
    property var frameDockRegistry
    property var frameSettings: ({})
    property Item xrayBackdrop
    property Item surfaceBackdrop
    component AppCard: SurfaceCard {
        theme: app.theme
        settings: app.frameSettings
        property string surfaceType: "clock"
        element: ({type: surfaceType, parentType: "clock"})
        outlined: true
        xrayBackdrop: app.xrayBackdrop
        surfaceBackdrop: app.surfaceBackdrop
    }
    property bool reduceMotion: theme.reduceMotion
    readonly property string frameSubtitle: "Hora y tiempo"
    readonly property var frameFooterHints: editing
        ? [{key:"✥",label:"Navegar",priority:2},{key:"A",label:"Seleccionar",priority:3},
           {key:"B",label:"Cancelar",priority:4}]
        : [{key:"✥",label:"Navegar",priority:2},{key:"A",label:"Abrir",priority:3},
           {key:"B",label:"Volver",priority:4}]
    signal closeRequested()
    readonly property bool compact: width < 650
    property string editorKey: ""
    property bool editing: false
    property real editorProgress: 0
    property real originY: 0
    property real originHeight: 48
    property int draftMinute: 0
    property int draftDays: 127
    property bool draftEnabled: true

    function focusContent() { Qt.callLater(function() { if (app.visible) Pad.focus(startButton) }) }
    function gamepadPress(code) {
        if (code === "BTN_EAST") {
            if (editing) finishEdit(false)
            else closeRequested()
            return
        }
        const d={BTN_DPAD_LEFT:[-1,0],BTN_DPAD_RIGHT:[1,0],BTN_DPAD_UP:[0,-1],BTN_DPAD_DOWN:[0,1]}[code]
        if (d) Pad.move(app.navigationScope || app,d[0],d[1])
        else if (code === "BTN_SOUTH") Pad.activate(app.navigationScope || app)
    }
    Keys.onPressed: function(event) {
        const codes={ [Qt.Key_Left]:"BTN_DPAD_LEFT", [Qt.Key_Right]:"BTN_DPAD_RIGHT",
            [Qt.Key_Up]:"BTN_DPAD_UP", [Qt.Key_Down]:"BTN_DPAD_DOWN",
            [Qt.Key_Return]:"BTN_SOUTH", [Qt.Key_Enter]:"BTN_SOUTH", [Qt.Key_Space]:"BTN_SOUTH",
            [Qt.Key_Escape]:"BTN_EAST" }
        if (codes[event.key]) { gamepadPress(codes[event.key]); event.accepted=true }
    }
    function beginEdit(key, source) {
        if (editorKey !== "" || !source) return
        const alarm=clockService.alarms.find(function(a) { return a.id === key })
        if (!alarm && clockService.alarms.length >= 32) return
        const point=source.mapToItem(alarmViewport,0,0)
        originY=Math.max(0,Math.min(alarmViewport.height-source.height,point.y))
        originHeight=source.height
        draftMinute=alarm ? alarm.minute : new Date().getHours()*60+new Date().getMinutes()
        draftDays=alarm ? alarm.days : Clock.everyDay
        draftEnabled=alarm ? alarm.enabled : true
        editorKey=key
        editing=true
        alarmViewport.contentY=0
        animateEditor(1)
    }
    function animateEditor(value) {
        editorAnimation.stop()
        editorAnimation.to=value
        editorAnimation.duration=reduceMotion ? 0 : 240
        editorAnimation.start()
    }
    function finishEdit(accept) {
        if (!editing) return
        alarmViewport.contentY=0
        if (accept) {
            if (editorKey === "new") clockService.add(draftMinute,draftDays,draftEnabled)
            else clockService.update(editorKey,draftMinute,draftDays,draftEnabled)
        }
        editing=false
        animateEditor(0)
    }
    function restoreEditorFocus() {
        const key=editorKey
        editorKey=""
        Qt.callLater(function() {
            if (!app.visible) return
            if (key !== "new") {
                for (let i=0;i<alarmRepeater.count;i++) {
                    const card=alarmRepeater.itemAt(i)
                    if (card && card.alarmId === key) { Pad.focus(card.editControl); return }
                }
            }
            Pad.focus(newButton)
        })
    }
    NumberAnimation {
        id: editorAnimation
        target: app
        property: "editorProgress"
        easing.type: Easing.InOutCubic
        onFinished: if (!app.editing && app.editorKey !== "") app.restoreEditorFocus()
    }
    onEditorProgressChanged: {
        if (editing && editorProgress >= 0.75 && !editorFocusPlaced) {
            editorFocusPlaced=true
            Qt.callLater(function() { if (app.editing) Pad.focus(acceptButton) })
        }
    }
    property bool editorFocusPlaced: false
    onEditingChanged: if (!editing) editorFocusPlaced=false
    onReduceMotionChanged: {
        if (reduceMotion && editorAnimation.running) {
            const value=editing ? 1 : 0
            editorAnimation.stop()
            editorProgress=value
            if (!editing) restoreEditorFocus()
        }
    }

    component ClockButton: FocusScope {
        id: control
        required property string label
        property bool selected: false
        property bool quiet: false
        property int labelSize: 15
        signal activated()
        readonly property bool gamepadFocusable: enabled && visible
        function gamepadActivate() { if (enabled) activated() }
        implicitWidth: Math.max(44,caption.implicitWidth+22)
        implicitHeight: 40
        Rectangle {
            anchors.fill: parent
            radius: 13
            color: control.selected ? app.theme.colors.primary :
                control.quiet ? "transparent" : app.theme.colors.surface_container_high
            border.width: control.activeFocus ? 2 : 1
            border.color: control.activeFocus ? app.theme.colors.primary : app.theme.colors.outline_variant
            opacity: control.enabled ? 1 : 0.45
        }
        Text {
            id: caption
            anchors.centerIn: parent
            text: control.label
            font.pixelSize: control.labelSize
            font.weight: Font.DemiBold
            color: control.selected ? app.theme.colors.on_primary : app.theme.colors.on_surface
            opacity: control.enabled ? 1 : 0.45
        }
        MouseArea {
            anchors.fill: parent
            enabled: control.enabled
            onClicked: { control.forceActiveFocus(); control.activated() }
        }
        Accessible.name: label
    }

    Flickable {
        id: page
        anchors.fill: parent
        clip: true
        interactive: app.compact || leftColumn.height > height
        contentWidth: width
        contentHeight: app.compact ? leftColumn.height+18+rightColumn.height : Math.max(height,leftColumn.height)
        boundsBehavior: Flickable.StopAtBounds
        Item {
            id: leftColumn
            width: app.compact ? page.width : (page.width-18)*0.55
            height: leftContent.implicitHeight
            Column {
                id: leftContent
                width: parent.width
                spacing: 14
                AppCard {
                    surfaceType: "clock-time"
                    width: parent.width
                    height: timeContent.implicitHeight+28
                    Column {
                        id: timeContent
                        x: 18; y: 14
                        width: parent.width-36
                        spacing: 3
                        Text {
                            width: parent.width
                            text: Qt.formatTime(app.clockService.now,"HH:mm:ss")
                            font.pixelSize: Math.max(30,Math.min(70,leftColumn.width*0.115))
                            font.weight: Font.DemiBold
                            font.features: ({ "tnum": 1 })
                            color: app.theme.colors.on_surface
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: Qt.locale("es_ES").toString(app.clockService.now,"dddd d 'de' MMMM yyyy")
                            font.pixelSize: Math.max(16,Math.min(24,leftColumn.width*0.045))
                            color: app.theme.colors.on_surface_variant
                            wrapMode: Text.WordWrap
                        }
                    }
                }
                Item {
                    id: lower
                    width: parent.width
                    readonly property bool stacked: width < 320
                    readonly property real dialSize: Math.min(260,stacked ? width-24 : (width-24)*0.43)
                    height: (stacked ? dialSize+12+watch.height : Math.max(dialSize,watch.height))+24
                    AppCard { anchors.fill: parent; surfaceType: "clock-stopwatch" }
                    Item {
                        id: dial
                        width: lower.dialSize; height: width
                        x: lower.stacked ? (lower.width-width)/2 : 12
                        y: lower.stacked ? 12 : (lower.height-height)/2
                        Rectangle {
                            anchors.fill: parent
                            radius: width/2
                            color: app.theme.colors.surface_container
                            border.width: 1
                            border.color: app.theme.colors.outline_variant
                        }
                        Repeater {
                            model: 60
                            delegate: Item {
                                required property int index
                                anchors.fill: parent
                                rotation: index*6
                                Rectangle {
                                    width: index%5 === 0 ? 3 : 1
                                    height: parent.height*(index%5 === 0 ? 0.065 : 0.025)
                                    x: (parent.width-width)/2
                                    y: parent.height*0.055
                                    radius: width/2
                                    color: app.theme.colors.on_surface_variant
                                }
                            }
                        }
                        Dux.DAnalogClock {
                            anchors.fill: parent
                            hours: app.clockService.now.getHours()
                            minutes: app.clockService.now.getMinutes()
                            seconds: app.clockService.now.getSeconds()
                            color: app.theme.colors.on_surface
                            backgroundColor: "transparent"
                            facePadding: parent.width*0.11
                            showSeconds: !app.reduceMotion
                        }
                    }
                    Column {
                        id: watch
                        x: lower.stacked ? 12 : dial.width+24
                        y: lower.stacked ? dial.y+dial.height+12 : (lower.height-height)/2
                        width: lower.stacked ? lower.width-24 : lower.width-dial.width-36
                        spacing: 8
                        Text { text: "Cronómetro"; color: app.theme.colors.on_surface_variant; font.pixelSize: 16 }
                        Text {
                            width: parent.width
                            text: Clock.stopwatchText(app.clockService.elapsedMs)
                            color: app.theme.colors.on_surface
                            font.pixelSize: Math.max(20,Math.min(38,watch.width*0.19))
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Flow {
                            width: parent.width
                            spacing: 6
                            ClockButton {
                                id: startButton
                                label: app.clockService.running ? "Pausar" : "Iniciar"
                                selected: true
                                onActivated: app.clockService.running ? app.clockService.pause() : app.clockService.start()
                            }
                            ClockButton {
                                label: "Vuelta"
                                enabled: app.clockService.running
                                onActivated: app.clockService.lap()
                            }
                            ClockButton {
                                label: "Reiniciar"
                                enabled: app.clockService.elapsedMs > 0
                                onActivated: app.clockService.reset()
                            }
                        }
                        Repeater {
                            model: app.clockService.laps.slice(0,5)
                            delegate: Text {
                                required property var modelData
                                text: Clock.stopwatchText(modelData)
                                color: app.theme.colors.on_surface_variant
                                font.pixelSize: 16
                            }
                        }
                    }
                }
                ClockButton {
                    visible: app.clockService.ringing.length > 0
                    label: "Detener alarmas"
                    selected: true
                    onActivated: app.clockService.ringing=[]
                }
            }
        }
        Item {
            id: rightColumn
            x: app.compact ? 0 : leftColumn.width+18
            y: app.compact ? leftColumn.height+18 : 0
            width: app.compact ? page.width : page.width-x
            height: app.compact ? alarmHeader.height+40+alarmViewport.contentHeight : app.height
            AppCard { anchors.fill: parent; surfaceType: "clock-alarms" }
            Row {
                id: alarmHeader
                x: 14; y: 14; width: parent.width-28
                spacing: 8
                height: 42*(1-app.editorProgress)
                opacity: 1-app.editorProgress
                clip: true
                Text {
                    width: Math.max(60,alarmHeader.width-newButton.width-8)
                    height: parent.height
                    text: "Alarmas"
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                    color: app.theme.colors.on_surface
                    verticalAlignment: Text.AlignVCenter
                }
                ClockButton {
                    id: newButton
                    label: "Nueva"
                    selected: true
                    enabled: app.editorKey === "" && app.clockService.alarms.length < 32
                    onActivated: app.beginEdit("new",newButton)
                }
            }
            Flickable {
                id: alarmViewport
                x: 14; y: alarmHeader.y+alarmHeader.height+12
                width: parent.width-28
                height: app.compact ? contentHeight : Math.max(0,parent.height-y-14)
                clip: true
                interactive: !app.compact
                contentWidth: width
                contentHeight: app.editorKey !== "" && app.editorProgress >= 0.99
                    ? editorCard.y+editorCard.height
                    : Math.max(alarmList.height,app.editorKey !== "" ? editorCard.y+editorCard.height : 0)
                boundsBehavior: Flickable.StopAtBounds
                Item {
                    id: alarmList
                    width: alarmViewport.width
                    height: Math.max(60,alarmCards.height)
                    x: app.editorProgress*(width+20)
                    opacity: 1-app.editorProgress
                    visible: app.editorProgress < 1
                    enabled: app.editorKey === ""
                    Column {
                        id: alarmCards
                        width: parent.width
                        spacing: 8
                        Text {
                            visible: app.clockService.alarms.length === 0
                            width: parent.width
                            text: "No hay alarmas configuradas."
                            color: app.theme.colors.on_surface_variant
                            font.pixelSize: 17
                            wrapMode: Text.WordWrap
                        }
                        Repeater {
                            id: alarmRepeater
                            model: app.clockService.alarms
                            delegate: AppCard {
                                id: card
                                surfaceType: "clock-alarm"
                                required property var modelData
                                readonly property string alarmId: modelData.id
                                property alias editControl: editButton
                                width: alarmCards.width
                                height: cardContent.implicitHeight+20
                                cornerRadius: 18
                                Column {
                                    id: cardContent
                                    x: 12; y: 10; width: parent.width-24
                                    spacing: 6
                                    Row {
                                        width: parent.width
                                        spacing: 6
                                        ClockButton {
                                            width: Math.max(60,cardContent.width-editButton.width-6)
                                            height: 44
                                            label: Clock.timeText(card.modelData.minute)
                                            labelSize: 24
                                            selected: card.modelData.enabled
                                            onActivated: {
                                                const id=card.alarmId
                                                app.clockService.toggle(id)
                                                Qt.callLater(function() {
                                                    for (let i=0;i<alarmRepeater.count;i++) {
                                                        const c=alarmRepeater.itemAt(i)
                                                        if (c && c.alarmId === id) { Pad.focus(c.timeControl); break }
                                                    }
                                                })
                                            }
                                            id: timeButton
                                        }
                                        ClockButton {
                                            id: editButton
                                            label: "Editar"
                                            onActivated: app.beginEdit(card.alarmId,card)
                                        }
                                    }
                                    Row {
                                        width: parent.width
                                        spacing: 4
                                        Repeater {
                                            model: ["L","M","X","J","V","S","D"]
                                            delegate: Rectangle {
                                                required property string modelData
                                                required property int index
                                                readonly property bool activeDay: !!(card.modelData.days & (1 << index))
                                                width: Math.max(16,Math.min(30,(cardContent.width-24)/7))
                                                height: width
                                                radius: width/2
                                                color: activeDay ? app.theme.colors.primary : "transparent"
                                                border.width: 1
                                                border.color: activeDay ? app.theme.colors.primary : app.theme.colors.outline_variant
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: parent.modelData
                                                    font.pixelSize: Math.max(10,parent.width*0.48)
                                                    color: parent.activeDay ? app.theme.colors.on_primary : app.theme.colors.on_surface_variant
                                                }
                                            }
                                        }
                                    }
                                    Text {
                                        visible: !card.modelData.enabled
                                        text: "Desactivada"
                                        color: app.theme.colors.on_surface_variant
                                        font.pixelSize: 14
                                    }
                                }
                                property alias timeControl: timeButton
                            }
                        }
                    }
                }
                AppCard {
                    id: editorCard
                    surfaceType: "clock-editor"
                    x: 0
                    y: app.originY*(1-app.editorProgress)
                    width: alarmViewport.width
                    height: app.originHeight+(Math.max(editorContent.implicitHeight+24,
                        app.compact ? 0 : app.height)-app.originHeight)*app.editorProgress
                    cornerRadius: 18
                    visible: app.editorKey !== ""
                    clip: true
                    Column {
                        id: editorContent
                        x: 12; y: 12; width: parent.width-24
                        spacing: 10
                        opacity: app.editorProgress
                        enabled: app.editing && app.editorProgress >= 0.75
                        Row {
                            width: parent.width
                            spacing: 6
                            Text {
                                width: Math.max(50,parent.width-acceptButton.width-6)
                                height: 40
                                text: app.editorKey === "new" ? "Nueva alarma" : "Editar alarma"
                                color: app.theme.colors.on_surface
                                font.pixelSize: 19
                                font.weight: Font.DemiBold
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                            ClockButton {
                                id: acceptButton
                                label: "Aceptar"
                                selected: true
                                onActivated: app.finishEdit(true)
                            }
                        }
                        Row {
                            spacing: 8
                            Column {
                                spacing: 4
                                Text { text: "Hora"; color: app.theme.colors.on_surface_variant; font.pixelSize: 14 }
                                Row {
                                    spacing: 4
                                    ClockButton {
                                        label: "−"
                                        onActivated: app.draftMinute=Clock.normalizeMinute(app.draftMinute-60)
                                    }
                                    Text {
                                        width: 36; height: 40
                                        text: Clock.pad(Math.floor(app.draftMinute/60))
                                        color: app.theme.colors.on_surface
                                        font.pixelSize: 23
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    ClockButton {
                                        label: "+"
                                        onActivated: app.draftMinute=Clock.normalizeMinute(app.draftMinute+60)
                                    }
                                }
                            }
                            Column {
                                spacing: 4
                                Text { text: "Minutos"; color: app.theme.colors.on_surface_variant; font.pixelSize: 14 }
                                Row {
                                    spacing: 4
                                    ClockButton {
                                        label: "−"
                                        onActivated: app.draftMinute=Clock.normalizeMinute(app.draftMinute-1)
                                    }
                                    Text {
                                        width: 36; height: 40
                                        text: Clock.pad(app.draftMinute%60)
                                        color: app.theme.colors.on_surface
                                        font.pixelSize: 23
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    ClockButton {
                                        label: "+"
                                        onActivated: app.draftMinute=Clock.normalizeMinute(app.draftMinute+1)
                                    }
                                }
                            }
                        }
                        Text { text: "Repetir"; color: app.theme.colors.on_surface_variant; font.pixelSize: 16 }
                        Flow {
                            width: parent.width
                            spacing: 4
                            Repeater {
                                model: ["L","M","X","J","V","S","D"]
                                delegate: ClockButton {
                                    required property int index
                                    required property string modelData
                                    label: modelData
                                    selected: !!(app.draftDays & (1 << index))
                                    onActivated: {
                                        const next=app.draftDays ^ (1 << index)
                                        if (next) app.draftDays=next
                                    }
                                }
                            }
                        }
                        ClockButton {
                            label: app.draftEnabled ? "Activada" : "Desactivada"
                            selected: app.draftEnabled
                            onActivated: app.draftEnabled=!app.draftEnabled
                        }
                        Flow {
                            width: parent.width
                            spacing: 6
                            ClockButton { label: "Cancelar"; onActivated: app.finishEdit(false) }
                            ClockButton {
                                visible: app.editorKey !== "new"
                                label: "Eliminar"
                                onActivated: {
                                    app.clockService.remove(app.editorKey)
                                    app.finishEdit(false)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/System"
import "../../Widgets"
import "../../Motion" as Physics

Item {
    id: lock
    required property var theme
    required property var services
    required property url wallpaper
    required property var notifications
    required property bool liveNotifications
    required property string unlockMode
    property bool reduceMotion: false
    property int motionMs: 250
    property bool islandOpen: false
    property bool playerExpanded: false
    property bool unlocking: false
    property real exitProgress: 0
    scale: reduceMotion ? 1 : 1 + gesture.progress*0.025 + exitProgress*0.12
    opacity: 1-exitProgress
    function beginUnlock() {
        if (unlocking || islandOpen || playerExpanded) return
        unlocking = true
        exitMotion.restart()
    }
    function gamepadPress(code) {
        if (unlocking) return
        if (code === "BTN_EAST") {
            if (islandOpen) islandOpen = false
            else if (playerExpanded) playerExpanded = false
            else closeRequested()
        } else if (code === "BTN_NORTH" && !playerExpanded) islandOpen = !islandOpen
        else if (!islandOpen && !playerExpanded) {
            const arrows = {BTN_DPAD_LEFT:"←", BTN_DPAD_UP:"↑", BTN_DPAD_RIGHT:"→", BTN_DPAD_DOWN:"↓"}
            if (unlockMode === "buttons" && arrows[code]) control.press(arrows[code])
            else if (unlockMode === "swipe" && code === "BTN_SOUTH") beginUnlock()
        }
    }
    readonly property var gamepadScope: islandOpen ? quickPanel : playerExpanded ? expandedPlayer : null
    NumberAnimation {
        id: exitMotion
        target: lock; property: "exitProgress"; to: 1; duration: lock.reduceMotion ? 1 : Math.round(lock.motionMs*1.7)
        easing.type: Easing.InOutCubic
        onFinished: lock.closeRequested()
    }
    readonly property real islandProgress: Math.max(0,Math.min(1,islandSpring.value))
    readonly property real playerProgress: Math.max(0,Math.min(1,playerSpring.value))
    Physics.SpatialSpring { id: islandSpring; reduceMotion: lock.reduceMotion }
    Physics.SpatialSpring { id: playerSpring; reduceMotion: lock.reduceMotion }
    onIslandOpenChanged: {
        if (islandOpen) playerExpanded=false
        islandSpring.retarget(islandOpen ? 1 : 0)
    }
    onPlayerExpandedChanged: playerSpring.retarget(playerExpanded ? 1 : 0)
    readonly property var lockInk: theme.lockColors
    readonly property var entries: liveNotifications ? notifications : demoEntries
    readonly property real inset: Math.min(104,Math.max(48,width*0.075))
    readonly property real topInset: Math.min(72,Math.max(40,height*0.09))
    readonly property real statusRight: inset+64
    readonly property real contentY: Math.max(290,height*0.52)
    readonly property real playerWidth: Math.min(430,width*0.38)
    property var demoEntries: [
        {summary:"Captura guardada",body:"Galería · Vista previa"},
        {summary:"Actualización disponible",body:"Sistema · Vista previa"}
    ]
    signal closeRequested()
    signal dismissRequested(int index)
    onVisibleChanged: if (visible) {
        exitMotion.stop()
        unlocking=false
        exitProgress=0
        gesture.progress=0
        islandOpen=false
        playerExpanded=false
        lock.forceActiveFocus()
    }
    MediaSession { id: mediaSession; services: lock.services; active: lock.visible }
    NetworkControl { id: network; active: lock.visible && lock.islandOpen }

    Rectangle { anchors.fill: parent; color: lock.lockInk.surface }
    Image {
        anchors.fill: parent
        source: lock.wallpaper.toString() ? lock.wallpaper : Qt.resolvedUrl("../../assets/lock-landscape.png")
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    // A neutral scrim protects the clock over detailed wallpaper.
    Rectangle {
        width: parent.width; height: Math.min(280,parent.height*0.40)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(lock.theme.wallpaperColors.scrim,0.52) }
            GradientStop { position: 0.55; color: Qt.alpha(lock.theme.wallpaperColors.scrim,0.24) }
            GradientStop { position: 1; color: Qt.alpha(lock.theme.wallpaperColors.scrim,0) }
        }
    }
    // The wallpaper accepts an upward swipe or mouse drag. Controls above it keep their input.
    MouseArea {
        id: gesture
        anchors.fill: parent
        enabled: lock.unlockMode === "swipe" && !lock.unlocking && !lock.islandOpen && !lock.playerExpanded
        preventStealing: true
        property real startY: 0
        property real progress: 0
        readonly property real threshold: Math.max(64,height*0.12)
        onPressed: function(mouse) { startY=mouse.y; progress=0 }
        onPositionChanged: function(mouse) {
            if (pressed) progress=Math.max(0,Math.min(1,(startY-mouse.y)/threshold))
        }
        onReleased: {
            if (progress >= 0.8) lock.beginUnlock()
            else progress=0
        }
        onCanceled: progress=0
        Behavior on progress {
            enabled: !gesture.pressed && !lock.unlocking
            NumberAnimation { duration: lock.reduceMotion ? 1 : Math.round(lock.motionMs*0.72); easing.type: Easing.OutCubic }
        }
    }
    Column {
        x: lock.inset; y: lock.topInset; spacing: 10
        Text {
            text: lock.services.timeText
            color: lock.theme.wallpaperColors.text
            style: Text.Outline; styleColor: Qt.alpha(lock.theme.wallpaperColors.scrim,0.38)
            font.pixelSize: 84; font.weight: Font.Medium; font.letterSpacing: -4
        }
        Text {
            x: 4
            text: Qt.locale("es_ES").toString(lock.services.now,"dddd d 'de' MMMM")
            color: lock.theme.wallpaperColors.text
            style: Text.Outline; styleColor: Qt.alpha(lock.theme.wallpaperColors.scrim,0.48)
            font.pixelSize: 19; font.weight: Font.Medium
        }
    }
    Item {
        id: island
        x: parent.width-lock.statusRight-width; y: lock.topInset; width: 194+116*lock.islandProgress; height: 56; z: 12
        activeFocusOnTab: true
        Accessible.name: "Centro de control"; Accessible.role: Accessible.Button
        Keys.onReturnPressed: lock.islandOpen=!lock.islandOpen
        Keys.onEnterPressed: lock.islandOpen=!lock.islandOpen
        Keys.onSpacePressed: lock.islandOpen=!lock.islandOpen
        Rectangle {
            anchors.fill: parent; radius: 28; color: lock.lockInk.glass
            visible: !lock.islandOpen
            border.width: island.activeFocus ? 2 : 0; border.color: lock.lockInk.accent
        }
        Row {
            anchors.centerIn: parent; spacing: 10
            Text {
                visible: lock.islandOpen
                text: "Control"; color: lock.lockInk.text
                font.pixelSize: 16; font.weight: Font.DemiBold
                anchors.verticalCenter: parent.verticalCenter
            }
            Glyph {
                name: "battery"; tint: lock.lockInk.accent
                width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: lock.services.hasBattery ? Math.round(lock.services.batteryLevel*100)+"%" : "—"
                color: lock.lockInk.text; font.pixelSize: 17
                anchors.verticalCenter: parent.verticalCenter
            }
            Rectangle {
                width: 1; height: 20; color: lock.lockInk.outline
                anchors.verticalCenter: parent.verticalCenter
            }
            Glyph {
                name: "notifications"; tint: lock.lockInk.text
                width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: lock.entries.length; color: lock.lockInk.text; font.pixelSize: 16
                anchors.verticalCenter: parent.verticalCenter
            }
            Glyph {
                visible: !lock.islandOpen
                name: "collapse"; tint: lock.lockInk.secondary
                width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            Accessible.name: "Centro de control"; Accessible.role: Accessible.Button
            onClicked: { island.forceActiveFocus(); lock.islandOpen=!lock.islandOpen }
        }
    }
    Rectangle {
        x: parent.width-lock.inset-48; y: lock.topInset+4; width: 48; height: 48; radius: 24; z: 12
        color: lock.lockInk.glass
        Glyph { anchors.centerIn: parent; width: 22; height: 22; name: "close"; tint: lock.lockInk.text }
        MouseArea {
            anchors.fill: parent
            Accessible.name: "Cerrar vista previa"; Accessible.role: Accessible.Button
            onClicked: lock.closeRequested()
        }
    }
    LockNotifications {
        x: lock.inset; width: Math.min(360,parent.width*0.34)
        height: implicitHeight
        y: lock.contentY
        wallpaperInk: lock.theme.wallpaperColors
        ink: lock.lockInk; entries: lock.entries
        onDismissed: function(index) { lock.dismissRequested(index) }
    }
    CompactMediaPlayer {
        id: player
        x: parent.width-lock.statusRight-width
        y: lock.topInset+72
        width: lock.playerWidth; height: 72
        ink: lock.lockInk; session: mediaSession; expandable: true
        opacity: (1-lock.islandProgress)*(1-lock.playerProgress)
        visible: !lock.islandOpen && !lock.playerExpanded
        enabled: !lock.islandOpen && !lock.playerExpanded
        onExpandRequested: lock.playerExpanded=true
    }
    UnlockControl {
        id: control
        width: Math.min(320,parent.width*0.38); height: 60
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 48
        ink: lock.lockInk; wallpaperInk: lock.theme.wallpaperColors; mode: lock.unlockMode
        onCompleted: lock.beginUnlock()
    }
    Item {
        anchors.fill: parent; z: 8; visible: lock.playerExpanded || lock.playerProgress > 0
        Rectangle { anchors.fill: parent; color: Qt.alpha(lock.lockInk.surface,0.44*lock.playerProgress) }
        MouseArea { anchors.fill: parent; enabled: lock.playerExpanded; onClicked: lock.playerExpanded=false }
        MediaPlayer {
            id: expandedPlayer
            readonly property real expandedWidth: Math.min(560,lock.width-2*lock.inset)
            x: (lock.width-lock.statusRight-lock.playerWidth)*(1-lock.playerProgress)+(lock.width-lock.inset-expandedWidth)*lock.playerProgress
            y: lock.topInset+72
            width: lock.playerWidth*(1-lock.playerProgress)+expandedWidth*lock.playerProgress
            height: 72+198*lock.playerProgress
            opacity: lock.playerProgress
            clip: true; enabled: lock.playerExpanded
            ink: lock.lockInk; theme: lock.theme; session: mediaSession
            MouseArea { anchors.fill: parent; z: -1 }
            onCollapseRequested: lock.playerExpanded=false
        }
    }
    Item {
        anchors.fill: parent; z: 10; visible: lock.islandProgress > 0 || lock.islandOpen
        Rectangle { anchors.fill: parent; color: Qt.alpha(lock.theme.wallpaperColors.scrim,0.22) }
        MouseArea { anchors.fill: parent; onClicked: lock.islandOpen=false }
    }
    Item {
        x: 0; y: lock.topInset-24; width: parent.width; height: parent.height; z: 11
        LockIslandSurface {
            anchors.fill: parent
            rightMargin: lock.statusRight
            ink: lock.lockInk; progress: lock.islandProgress
        }
    }
    LockQuickPanel {
        id: quickPanel
        x: parent.width-lock.statusRight-width; y: lock.topInset+64+8*(1-lock.islandProgress); z: 11
        visible: lock.islandProgress > 0 || lock.islandOpen
        opacity: lock.islandProgress
        enabled: lock.islandOpen
        theme: lock.theme; ink: lock.lockInk; services: lock.services
        network: network; notificationCount: lock.entries.length
    }
    focus: true
    Keys.onPressed: function(event) {
        if (lock.unlocking) { event.accepted=true; return }
        const keys = {}
        keys[Qt.Key_Left]="←"; keys[Qt.Key_Up]="↑"; keys[Qt.Key_Right]="→"; keys[Qt.Key_Down]="↓"
        if (event.key === Qt.Key_Escape) {
            if (lock.islandOpen) lock.islandOpen=false
            else if (lock.playerExpanded) lock.playerExpanded=false
            else lock.closeRequested()
        }
        else if (lock.islandOpen || lock.playerExpanded || lock.unlocking) return
        else if (event.key === Qt.Key_A || event.key === Qt.Key_Select ||
                 event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            lock.beginUnlock()
        else if (lock.unlockMode === "buttons" && keys[event.key]) control.press(keys[event.key])
        else return
        event.accepted=true
    }
}

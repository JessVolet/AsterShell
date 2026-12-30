pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.DCommon.Common
import qs.DCommon.Widgets as Dux
import "../../Widgets"

Item {
    id: hero
    required property var theme
    required property var entry
    property var settings: ({})
    property Item xrayBackdrop
    property Item surfaceBackdrop
    property bool reduceMotion: false
    property int currentIndex: 0
    property int pageCount: 0
    signal pageSelected(int index)
    signal triggered()
    readonly property bool gamepadFocusable: true
    readonly property bool gamepadSkipChildren: true
    readonly property bool interactiveHot: stateLayer.hovered || hero.activeFocus
    readonly property var shapeCycle: ["cookie9", "softBurst", "sunny", "cookie7", "pentagon"]
    property string lastEntryId: ""

    Timer {
        id: autoRotate
        interval: 6000
        repeat: true
        running: hero.visible && hero.pageCount > 1 && !hero.reduceMotion && !hero.interactiveHot
        onTriggered: hero.pageSelected((hero.currentIndex + 1) % hero.pageCount)
    }

    function selectPage(index) {
        if (hero.pageCount > 0) {
            autoRotate.restart()
            hero.pageSelected((index + hero.pageCount) % hero.pageCount)
        }
    }

    function gamepadActivate() {
        if (!reduceMotion) stateLayer.pressRipple(hero.width * 0.5, hero.height * 0.5)
        triggered()
    }
    function playSwapAnimation() {
        swapAnim.stop()
        if (reduceMotion) {
            contentColumn.opacity = 1
            contentShift.x = 0
            artGroup.opacity = 1
            artShift.x = 0
            return
        }
        contentColumn.opacity = 0.25
        contentShift.x = 18
        artGroup.opacity = 0.35
        artShift.x = 24
        swapAnim.start()
    }

    onEntryChanged: {
        const nextId = entry ? (entry.id || entry.name || "") : ""
        if (nextId !== lastEntryId) {
            if (lastEntryId !== "") playSwapAnimation()
            lastEntryId = nextId
        }
    }
    onReduceMotionChanged: if (reduceMotion) {
        swapAnim.stop()
        contentColumn.opacity = 1
        contentShift.x = 0
        artGroup.opacity = 1
        artShift.x = 0
    }

    implicitHeight: 190
    clip: true

    SurfaceCard {
        anchors.fill: parent
        theme: hero.theme
        settings: hero.settings
        element: ({type:"software-featured",parentType:"software",defaultTone:"primary_container"})
        xrayBackdrop: hero.xrayBackdrop
        surfaceBackdrop: hero.surfaceBackdrop
        cornerRadius: 22
    }

    // Layered M3 vector shapes inside the clipped card surface.
    Item {
        anchors.fill: parent
        clip: true
        Dux.DMaterialShape {
            width: Math.min(hero.height * 1.45, hero.width * 0.52)
            height: width
            anchors.right: parent.right
            anchors.rightMargin: -width * 0.22
            anchors.verticalCenter: parent.verticalCenter
            shape: hero.shapeCycle[hero.currentIndex % hero.shapeCycle.length]
            color: hero.theme.colors.primary
            opacity: hero.interactiveHot ? 0.16 : 0.11
            scale: stateLayer.isPressed ? 0.96 : (hero.interactiveHot ? 1.05 : 1.0)
            rotation: hero.currentIndex * 32 + (hero.interactiveHot ? 12 : 0)
            respectThemeShape: false

            Behavior on opacity {
                enabled: !hero.reduceMotion
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                enabled: !hero.reduceMotion
                NumberAnimation { duration: 360; easing.type: Easing.OutBack; easing.overshoot: 1.25 }
            }
            Behavior on rotation {
                enabled: !hero.reduceMotion
                NumberAnimation { duration: 480; easing.type: Easing.OutCubic }
            }
        }
        Dux.DMaterialShape {
            width: Math.min(110, hero.height * 0.62)
            height: width
            anchors.left: parent.left
            anchors.leftMargin: -width * 0.32
            anchors.bottom: parent.bottom
            anchors.bottomMargin: -width * 0.42
            shape: "oval"
            color: hero.theme.colors.tertiary
            opacity: 0.10
            rotation: -18 + hero.currentIndex * 18
            respectThemeShape: false

            Behavior on rotation {
                enabled: !hero.reduceMotion
                NumberAnimation { duration: 420; easing.type: Easing.OutCubic }
            }
        }
    }

    Dux.StateLayer {
        id: stateLayer
        anchors.fill: parent
        hovered: containsMouse
        focused: hero.activeFocus
        stateColor: hero.theme.colors.primary
        cornerRadius: 22
        enableRipple: !hero.reduceMotion && Style.enableRippleEffects
        enabledCursorShape: Qt.PointingHandCursor
        onClicked: {
            hero.forceActiveFocus()
            hero.triggered()
        }
    }

    Column {
        id: contentColumn
        x: 22
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(80, hero.width * 0.60 - 26)
        spacing: 8
        transform: Translate { id: contentShift }

        Text {
            text: "Destacado"
            color: hero.theme.colors.primary
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            text: hero.entry.name || hero.entry.id || ""
            color: hero.theme.colors.on_primary_container
            font.pixelSize: 30
            font.weight: Font.Bold
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: hero.entry.summary || "Consulta la ficha de esta aplicación."
            color: hero.theme.colors.on_primary_container
            font.pixelSize: 15
            maximumLineCount: 2
            elide: Text.ElideRight
            wrapMode: Text.WordWrap
        }
        ActionChip {
            theme: hero.theme
            label: "Ver detalles"
            icon: "chevron_right"
            checked: true
            onTriggered: hero.triggered()
        }
    }

    Item {
        id: artGroup
        anchors.right: parent.right
        anchors.rightMargin: 28
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(108, hero.width * 0.24)
        height: width
        transform: Translate { id: artShift }

        Dux.DMaterialShape {
            anchors.centerIn: parent
            width: parent.width * 1.12
            height: width
            shape: hero.shapeCycle[(hero.currentIndex + 1) % hero.shapeCycle.length]
            color: hero.theme.colors.primary
            opacity: hero.interactiveHot ? 0.22 : 0.14
            rotation: hero.interactiveHot ? 18 : 0
            respectThemeShape: false
            Behavior on opacity {
                enabled: !hero.reduceMotion
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
            Behavior on rotation {
                enabled: !hero.reduceMotion
                NumberAnimation { duration: 380; easing.type: Easing.OutCubic }
            }
        }

        Image {
            id: art
            anchors.fill: parent
            anchors.margins: 8
            source: hero.entry.icon || (Quickshell.iconPath(hero.entry.id, "application-x-executable") || "")
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            visible: status === Image.Ready
        }
        Glyph {
            anchors.centerIn: parent
            width: Math.min(72, parent.width * 0.72)
            height: width
            visible: art.status !== Image.Ready
            name: "system.apps"
            tint: hero.theme.colors.primary
        }
    }

    FocusCorners {
        anchors.fill: parent
        active: hero.activeFocus
        color: hero.theme.colors.primary
        reduceMotion: hero.reduceMotion
        cornerRadius: 20
        strokeWidth: 3
        z: 3
    }

    Row {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 6
        spacing: 4
        z: 5
        Repeater {
            model: hero.pageCount
            delegate: Item {
                id: dot
                required property int index
                readonly property bool current: dot.index === hero.currentIndex
                readonly property bool gamepadFocusable: true
                width: current ? 38 : 24
                height: 28
                function gamepadActivate() { hero.selectPage(index) }
                Behavior on width {
                    enabled: !hero.reduceMotion
                    NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.15 }
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: dot.current ? 28 : (dotPointer.containsMouse ? 14 : 9)
                    height: 9
                    radius: 4.5
                    color: dot.current
                        ? hero.theme.colors.primary
                        : Qt.alpha(hero.theme.colors.on_primary_container, dotPointer.containsMouse ? 0.85 : 0.45)
                    border.width: dot.activeFocus ? 2 : 0
                    border.color: hero.theme.colors.on_primary_container
                    Behavior on width {
                        enabled: !hero.reduceMotion
                        NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                    }
                    Behavior on color {
                        enabled: !hero.reduceMotion
                        ColorAnimation { duration: 160 }
                    }
                }
                MouseArea {
                    id: dotPointer
                    anchors.fill: parent
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: hero.selectPage(dot.index)
                }
            }
        }
    }

    ParallelAnimation {
        id: swapAnim
        NumberAnimation { target: contentColumn; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation { target: contentShift; property: "x"; to: 0; duration: 280; easing.type: Easing.OutCubic }
        NumberAnimation { target: artGroup; property: "opacity"; to: 1; duration: 240; easing.type: Easing.OutCubic }
        NumberAnimation { target: artShift; property: "x"; to: 0; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 0.9 }
    }

    Keys.onReturnPressed: hero.triggered()
}

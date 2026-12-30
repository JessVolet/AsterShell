import QtQuick

FocusScope {
    id: face
    required property var config
    required property string prompt
    required property string feedback
    required property bool busy
    required property bool authenticated
    property var controller: null
    property int wakeSerial: 0
    property real presentation: 0
    readonly property int motionDuration: config.reduceMotion ? 0 : 260
    function showPresentation() {
        presentationAnimation.stop()
        if (config.reduceMotion) { presentation=1; return }
        presentation=0
        presentationAnimation.to=1
        presentationAnimation.start()
    }
    onWakeSerialChanged: if (wakeSerial > 0 && !authenticated) showPresentation()
    onAuthenticatedChanged: {
        if (!authenticated) return
        presentationAnimation.stop()
        presentationAnimation.to=0
        presentationAnimation.start()
    }
    Component.onCompleted: showPresentation()
    NumberAnimation {
        id: presentationAnimation
        target: face; property: "presentation"
        duration: face.motionDuration
        easing.type: Easing.OutCubic
    }
    signal submitted(string response)
    Connections {
        target: face.controller
        function onNavigation(code) {
            if (!face.activeFocus || face.authenticated) return
            if (keyboard.visible) keyboard.gamepadPress(code)
            else if (code === "BTN_SOUTH") {
                if (input.text.length) input.submitEntry()
                else keyboard.open(input, input.text, true)
            } else if (code === "BTN_EAST") input.clear()
        }
    }
    Rectangle { anchors.fill: parent; color: face.config.surface || "#181820" }
    Image {
        anchors.fill: parent
        source: face.config.wallpaper || ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(face.config.scrim || "#161620",0.48)
    }
    Column {
        opacity: face.presentation
        transform: Translate { y: (1-face.presentation)*16 }
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(24,parent.height*0.12)
        spacing: 6
        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            color: face.config.wallpaperText || "white"
            font.pixelSize: Math.min(86,face.height*0.15)
            font.weight: Font.Medium
            property date now: new Date()
            text: Qt.formatTime(now, face.config.clockTwelveHour
                ? (face.config.clockSeconds ? "h:mm:ss AP" : "h:mm AP")
                : (face.config.clockSeconds ? "HH:mm:ss" : "HH:mm"))
            Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now=new Date() }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: face.config.wallpaperText || "white"
            font.pixelSize: 18
            text: Qt.locale().toString(new Date(),"dddd d MMMM")
        }
    }
    Rectangle {
        opacity: face.presentation
        transform: Translate { y: (1-face.presentation)*20 }
        anchors.centerIn: parent
        width: Math.min(380,parent.width-32); height: form.implicitHeight+36
        radius: 24; color: Qt.alpha(face.config.surface || "#24242c",0.94)
        Column {
            id: form
            anchors.fill: parent; anchors.margins: 18
            spacing: 10
            Text {
                text: face.authenticated ? "Sesión desbloqueada" : "Desbloquear V-Shell"
                color: face.config.text || "white"
                font.pixelSize: 20; font.weight: Font.DemiBold
            }
            Rectangle {
                width: parent.width; height: 48; radius: 16
                color: Qt.alpha(face.config.text || "white",0.12)
                border.width: input.activeFocus ? 2 : 0
                border.color: face.config.accent || "#aabbff"
                TextInput {
                    id: input
                    objectName: "lockPassword"
                    anchors.fill: parent; anchors.margins: 12
                    color: face.config.text || "white"
                    font.pixelSize: 17
                    echoMode: TextInput.Password
                    inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                    enabled: !face.authenticated
                    focus: true
                    onAccepted: submitEntry()
                    Component.onCompleted: forceActiveFocus()
                    function submitEntry() {
                        if (!text.length || face.authenticated) return
                        const response=text
                        clear()
                        face.submitted(response)
                    }
                    function applyVirtualText(value) { text = value }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 12; visible: !input.text.length
                    text: face.prompt
                    color: face.config.text || "white"; opacity: 0.65
                    font.pixelSize: 16
                }
            }
            Rectangle {
                width: parent.width; height: 42; radius: 21
                color: face.config.accent || "#aabbff"
                Text {
                    anchors.centerIn: parent
                    text: face.busy ? "Autenticando…" : "Entrar"
                    color: face.config.onAccent || "#181820"; font.weight: Font.DemiBold
                }
                MouseArea { anchors.fill: parent; onClicked: input.submitEntry() }
            }
            Rectangle {
                objectName: "lockKeyboardButton"
                width: parent.width; height: 38; radius: 19
                color: Qt.alpha(face.config.text || "white",0.12)
                Text {
                    anchors.centerIn: parent
                    text: "Teclado en pantalla"
                    color: face.config.text || "white"
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: !face.authenticated
                    onClicked: keyboard.open(input,input.text,true)
                }
            }
            Text {
                width: parent.width; visible: !!text
                text: face.feedback
                color: face.config.text || "white"
                wrapMode: Text.WordWrap; font.pixelSize: 14
            }
        }
    }
    ControllerKeyboard {
        id: keyboard
        objectName: "lockKeyboard"
        anchors.fill: parent
        z: 2
        theme: ({colors: face.config.keyboardColors || ({
            scrim: "#101018", surface: "#24242c", surface_container_high: "#34343e",
            on_surface: "#ffffff", outline_variant: "#777784", primary: "#aabbff",
            primary_container: "#39456b", on_primary_container: "#ffffff"
        })})
        onClosed: input.forceActiveFocus()
    }
}

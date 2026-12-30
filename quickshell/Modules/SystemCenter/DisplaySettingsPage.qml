pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window

Item {
    id: page
    required property var theme
    required property var preferences
    property bool fullscreen: false
    property int effectiveScale: 100
    property bool showBack: false


    readonly property string screenName: Screen.name || "Pantalla actual"
    readonly property string logicalResolution: Screen.width > 0 && Screen.height > 0
        ? Math.round(Screen.width) + " × " + Math.round(Screen.height) + " px"
        : "No disponible"
    readonly property string pixelRatioText: Screen.devicePixelRatio > 0
        ? Number(Screen.devicePixelRatio).toFixed(2) + "×"
        : "No disponible"

    signal commandRequested(string command, var value)
    signal navigateRequested(string section)
    signal backRequested()

    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        anchors.margins: 24
        contentWidth: width
        contentHeight: body.implicitHeight + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        reduceMotion: page.preferences.reduceMotion

        Column {
            id: body
            width: scroll.width
            spacing: 12

            Row {
                width: parent.width
                spacing: 12

                Rectangle {
                    visible: page.showBack
                    width: visible ? 44 : 0
                    height: 44
                    radius: 22
                    color: page.theme.colors.surface_container_high
                    border.width: activeFocus ? 2 : 0
                    border.color: page.theme.colors.primary
                    readonly property bool gamepadFocusable: visible
                    function gamepadActivate() { page.backRequested() }
                    activeFocusOnTab: visible
                    Accessible.role: Accessible.Button
                    Accessible.name: "Volver"
                    Accessible.onPressAction: gamepadActivate()

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: page.theme.colors.on_surface
                        font.pixelSize: 32
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: page.showBack
                        onClicked: page.backRequested()
                    }
                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            page.backRequested()
                            event.accepted = true
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Pantalla e interfaz"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
            }

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Escala automática según la resolución. Ajusta el tamaño adicional para tu pantalla."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 16
            }

            Rectangle {
                width: parent.width
                height: screenInfo.implicitHeight + 28
                radius: 16
                color: page.theme.colors.surface_container

                Column {
                    id: screenInfo
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 4

                    Text {
                        width: parent.width
                        text: page.screenName
                        color: page.theme.colors.on_surface
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: "Resolución lógica: " + page.logicalResolution + " · DPR: " + page.pixelRatioText
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        text: "Lectura de la ventana activa (solo lectura)."
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                }
            }

            Text {
                width: parent.width
                text: "Escala efectiva: " + page.effectiveScale + "%"
                color: page.theme.colors.primary
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }

            NumberControl {
                theme: page.theme
                label: "Escala %"
                value: page.preferences.uiScalePercent
                minimum: 80
                maximum: 140
                step: 5
                onValueRequested: function(value) { page.preferences.uiScalePercent = value }
            }

            SettingAction {
                theme: page.theme
                label: "Pantalla completa"
                trailing: page.fullscreen ? "Sí" : "No"
                onTriggered: page.commandRequested("fullscreen", null)
            }

            SettingToggle {
                theme: page.theme
                label: "Animaciones reducidas"
                description: "Reduce el movimiento de las transiciones."
                checked: page.preferences.reduceMotion
                onToggled: function(value) { page.preferences.reduceMotion = value }
            }

            SettingAction {
                theme: page.theme
                label: "Frame e isla"
                description: "Muescas, vidrio y duración del movimiento"
                onTriggered: page.navigateRequested("appearance:surfaces")
            }

            SettingAction {
                theme: page.theme
                label: "Editar inicio"
                description: "Distribución de widgets"
                onTriggered: page.commandRequested("home", null)
            }

            Rectangle {
                width: parent.width
                height: 1
                color: page.theme.colors.outline_variant
            }

            Text {
                width: parent.width
                text: "Modos y salidas externas"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }

            DisplayBrightness {
                width: parent.width
                theme: page.theme
            }

            DisplayOutputs {
                width: parent.width
                theme: page.theme
                onTrialStarted: scroll.contentY = 0
            }
        }
    }
}

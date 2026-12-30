pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: page
    required property var theme
    required property var preferences
    property var haptics: null
    property bool showBack: false
    property string feedbackText: ""
    signal backRequested()

    readonly property int intensityMinimum: 0
    readonly property int intensityMaximum: 100
    readonly property int intensityStep: 10
    readonly property bool serviceBound: !!page.haptics
    readonly property bool serviceAvailable: serviceBound && !!page.haptics.available
    readonly property bool serviceUnsupported: serviceBound && !!page.haptics.unsupported
    readonly property bool serviceForeground: serviceBound && !!page.haptics.foreground
    readonly property bool serviceBusy: serviceBound && !!(page.haptics.pendingId)
    readonly property bool canTest: serviceAvailable && serviceForeground && !serviceBusy
        && page.preferences.hapticsEnabled && page.preferences.hapticsIntensity > 0

    readonly property string statusText: {
        if (!page.preferences.hapticsEnabled)
            return "La respuesta háptica está desactivada."
        if (page.preferences.hapticsIntensity <= 0)
            return "La intensidad está en 0 %. Súbela para notar la vibración."
        if (!page.serviceBound)
            return "El servicio háptico no está conectado en esta vista. Los cambios se guardan en las preferencias."
        if (page.serviceUnsupported)
            return "El mando o Dconsole informó que la vibración no es compatible."
        if (!page.serviceAvailable)
            return "Dconsole no está disponible para enviar vibración en este momento."
        if (!page.serviceForeground)
            return "La prueba solo se envía con la shell en primer plano y sin sesión de juego activa."
        if (page.serviceBusy)
            return "Enviando pulso de prueba…"
        return "Listo para probar la vibración breve del mando mediante Dconsole."
    }

    function setIntensity(value) {
        page.preferences.hapticsIntensity = Math.max(page.intensityMinimum,
            Math.min(page.intensityMaximum, Math.round(value)))
    }

    function testPulse(kind) {
        if (!page.serviceBound) {
            page.feedbackText = "Servicio háptico no enlazado."
            return
        }
        if (!page.preferences.hapticsEnabled) {
            page.feedbackText = "Activa la respuesta háptica para probarla."
            return
        }
        if (page.preferences.hapticsIntensity <= 0) {
            page.feedbackText = "Ajusta la intensidad por encima de 0 % para probar."
            return
        }
        if (page.serviceUnsupported) {
            page.feedbackText = "Este mando no admite vibración."
            return
        }
        if (!page.serviceAvailable) {
            page.feedbackText = "Dconsole no está disponible."
            return
        }
        if (!page.serviceForeground) {
            page.feedbackText = "Cierra la sesión de juego y mantén la shell activa para probar."
            return
        }
        if (page.serviceBusy) {
            page.feedbackText = "Espera a que termine el pulso anterior."
            return
        }
        page.haptics.pulse(kind || "confirm")
        page.feedbackText = "Pulso breve enviado (" + page.preferences.hapticsIntensity + " %)."
    }

    onVisibleChanged: if (!visible) feedbackText = ""

    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        anchors.margins: 24
        reduceMotion: page.preferences.reduceMotion
        contentWidth: width
        contentHeight: body.implicitHeight + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: body
            width: scroll.width
            spacing: 14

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
                    text: "Respuesta háptica"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
            }

            Text {
                width: parent.width
                text: "Configura la vibración de la interfaz mediante Dconsole. Las preferencias se guardan en StateStore y se aplican al instante si el mando lo admite."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 16
                wrapMode: Text.WordWrap
            }

            SettingToggle {
                theme: page.theme
                label: "Activar respuesta háptica"
                description: "Emite pulsos breves al mover el foco, confirmar o llegar a un límite."
                checked: page.preferences.hapticsEnabled
                onToggled: function(value) {
                    page.preferences.hapticsEnabled = value
                    page.feedbackText = ""
                }
            }

            Text {
                width: parent.width
                text: "Intensidad"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }

            NumberControl {
                theme: page.theme
                label: "Intensidad %"
                value: page.preferences.hapticsIntensity
                minimum: page.intensityMinimum
                maximum: page.intensityMaximum
                step: page.intensityStep
                enabled: page.preferences.hapticsEnabled
                opacity: page.preferences.hapticsEnabled ? 1 : 0.55
                onValueRequested: function(value) {
                    page.setIntensity(value)
                    page.feedbackText = ""
                }
            }

            Text {
                width: parent.width
                text: "Nivel guardado: " + page.preferences.hapticsIntensity + " % · Rango de 0 % a 100 % en pasos de 10 %."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }

            Rectangle {
                width: parent.width
                height: 1
                color: page.theme.colors.outline_variant
            }

            Text {
                width: parent.width
                text: "Prueba"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }

            SettingAction {
                theme: page.theme
                label: page.serviceBusy ? "Enviando pulso…" : "Probar vibración breve"
                description: "Usa el perfil de confirmación de HapticService."
                trailing: page.serviceBusy ? "…" : "›"
                enabled: page.canTest
                onTriggered: page.testPulse("confirm")
            }

            Rectangle {
                width: parent.width
                implicitHeight: statusColumn.implicitHeight + 24
                radius: 16
                color: page.theme.colors.surface_container

                Column {
                    id: statusColumn
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 4

                    Text {
                        width: parent.width
                        text: page.statusText
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        width: parent.width
                        visible: page.feedbackText.length > 0
                        text: page.feedbackText
                        color: page.theme.colors.on_surface
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}

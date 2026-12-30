pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/System/NotificationPolicy.js" as Policy

Item {
    id: page
    required property var theme
    required property var preferences
    property var service: null
    property string selected: ""
    readonly property var rules: Policy.parse(preferences.notificationRulesJson || "{}")
    readonly property var applications: {
        const names = service ? service.seenApplications || [] : []
        const result = names.slice()
        for (const key of Object.keys(rules))
            if (!result.some(name => Policy.key(name) === key)) result.push(key)
        return result
    }
    function setMode(mode) {
        if (!selected) return
        preferences.notificationRulesJson = Policy.update(preferences.notificationRulesJson, selected, mode)
    }
    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        anchors.margins: 24
        contentWidth: width
        contentHeight: body.implicitHeight + 24
        clip: true
        reduceMotion: page.preferences.reduceMotion
        Column {
            id: body
            width: scroll.width
            spacing: 12
            Text {
                text: "Notificaciones"
                color: page.theme.colors.on_surface
                font.pixelSize: 30
                font.weight: Font.Bold
            }
            SettingToggle {
                theme: page.theme
                label: "Servidor de notificaciones"
                description: "Reinicia la shell para aplicar. Solo puede haber un servidor activo."
                checked: page.preferences.notificationServerEnabled
                onToggled: function(value) { page.preferences.notificationServerEnabled = value }
            }
            SettingToggle {
                theme: page.theme
                label: "No molestar"
                description: "Silencia las ventanas emergentes y conserva el historial."
                checked: page.preferences.doNotDisturb
                onToggled: function(value) { page.preferences.doNotDisturb = value }
            }
            Text {
                text: "Reglas por aplicación"
                color: page.theme.colors.on_surface
                font.pixelSize: 21
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: page.applications.length ? "Las aplicaciones aparecen al recibir su primer aviso."
                    : "Aún no hay aplicaciones registradas. Recibe un aviso para configurar su regla."
                color: page.theme.colors.on_surface_variant
                wrapMode: Text.WordWrap
            }
            Repeater {
                model: page.applications
                delegate: SettingAction {
                    required property string modelData
                    theme: page.theme
                    label: modelData
                    description: ({normal:"Mostrar avisos", silent:"Solo historial", ignore:"Ignorar"})[Policy.mode(page.rules, modelData)]
                    checked: page.selected === modelData
                    onTriggered: page.selected = page.selected === modelData ? "" : modelData
                }
            }
            Column {
                width: parent.width
                spacing: 8
                visible: !!page.selected
                Repeater {
                    model: [{id:"normal",label:"Mostrar avisos e historial"},
                        {id:"silent",label:"Solo historial"}, {id:"ignore",label:"Ignorar avisos"}]
                    delegate: SettingAction {
                        required property var modelData
                        theme: page.theme
                        label: modelData.label
                        checked: Policy.mode(page.rules, page.selected) === modelData.id
                        onTriggered: page.setMode(modelData.id)
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets" as Controls

Item {
    id: page
    required property var theme
    required property var backend
    property bool showBack: false
    property bool reduceMotion: page.theme && page.theme.reduceMotion === true
    property string profileParamName: "profile"

    signal backRequested()
    signal textEntryRequested(var field, string value, bool secret)
    signal profileApplied(string deviceId, string profileId)

    property var status: null
    property var profiles: []
    property bool statusLoaded: false
    property bool profilesLoaded: false

    property string statusRequestId: ""
    property string profilesRequestId: ""
    property string applyRequestId: ""
    property string applyTargetDeviceId: ""
    property string applyTargetProfileId: ""

    property string pendingProfileId: ""
    property string statusMessage: ""
    property string errorText: ""
    property bool failed: false

    readonly property bool connected: !!backend && !!backend.connected
    readonly property bool loading: statusRequestId !== "" || profilesRequestId !== ""
    readonly property bool applying: applyRequestId !== ""
    readonly property bool busy: loading || applying
    readonly property bool confirming: pendingProfileId !== ""
    readonly property bool hasUnsaved: confirming || creator.editing

    readonly property var devices: status && Array.isArray(status.devices) ? status.devices : []
    readonly property string activeDeviceId: {
        if (status && status.device_id) return String(status.device_id)
        if (devices.length && devices[0] && devices[0].device_id) return String(devices[0].device_id)
        return ""
    }
    readonly property var activeDevice: {
        if (!activeDeviceId) return null
        return devices.find(function(d) {
            return d && String(d.device_id || "") === activeDeviceId
        }) || null
    }
    readonly property string activeDeviceLabel: {
        if (!activeDevice) return ""
        return String(activeDevice.alias || activeDevice.name || activeDevice.device_id || "Mando activo")
    }
    readonly property string activeProfileId: {
        if (activeDevice) {
            const devProfile = activeDevice.profile_id || activeDevice.profile || activeDevice.active_profile || activeDevice.profile_name
            if (devProfile) return String(devProfile)
        }
        if (status) {
            const statusProfile = status.profile_id || status.profile || status.active_profile || status.profile_name
            if (statusProfile) return String(statusProfile)
        }
        return ""
    }
    readonly property var activeProfile: findProfile(activeProfileId)
    readonly property var pendingProfile: findProfile(pendingProfileId)
    readonly property string blockedReason: {
        if (!connected) return "Dconsole no está conectado."
        if (backend && backend.isolated) return "El cambio de perfil está desactivado en la sesión aislada."
        if (backend && (backend.session || backend.activeGame)) return "Termina la sesión de juego antes de cambiar el perfil del mando activo."
        if (!statusLoaded) return ""
        if (!activeDeviceId || !activeDevice) return "No hay un mando activo disponible para asignar un perfil."
        return ""
    }
    readonly property bool canSelectProfile: connected && !busy && statusLoaded && profilesLoaded && blockedReason === ""
    readonly property var confirmScope: confirmPanel

    function findProfile(id) {
        if (!id) return null
        const target = String(id)
        return profiles.find(function(p) { return p.id === target }) || null
    }

    function profileLabel(id) {
        const item = findProfile(id)
        return item ? item.label : (id ? String(id) : "Sin perfil")
    }

    function normalizeProfile(raw) {
        if (typeof raw === "string") {
            const clean = raw.trim()
            if (!clean) return null
            return { id: clean, label: clean, description: "", builtin: false, raw: raw }
        }
        if (!raw || typeof raw !== "object") return null
        const id = String(raw.id || raw.profile_id || raw.name || "").trim()
        if (!id) return null
        const label = String(raw.display_name || raw.label || raw.title || raw.name || id).trim() || id
        const description = String(raw.description || "").trim()
        const builtin = !!(raw.builtin || raw.built_in || raw.is_default || raw.default)
        return { id: id, label: label, description: description, builtin: builtin, raw: raw }
    }

    function extractProfiles(data) {
        const list = Array.isArray(data)
            ? data
            : (data && Array.isArray(data.profiles) ? data.profiles : [])
        const seen = ({})
        const out = []
        for (let i = 0; i < list.length; i++) {
            const item = normalizeProfile(list[i])
            if (!item || seen[item.id]) continue
            seen[item.id] = true
            out.push(item)
        }
        return out
    }

    function applyStatus(value) {
        if (!value || typeof value !== "object") return
        const previousDeviceId = activeDeviceId
        status = value
        statusLoaded = true
        if (value.error) {
            errorText = String(value.error)
            failed = true
        }
        const nextDeviceId = activeDeviceId
        if (confirming && (nextDeviceId !== previousDeviceId || !activeDevice)) {
            pendingProfileId = ""
            statusMessage = "El mando activo cambió. Vuelve a seleccionar el perfil."
            failed = false
        }
    }

    function refresh() {
        if (!connected) {
            clearState()
            errorText = "Dconsole no está conectado."
            failed = true
            return
        }
        errorText = ""
        failed = false
        if (!statusRequestId) statusRequestId = backend.request("status")
        if (!profilesRequestId) profilesRequestId = backend.request("list_profiles")
    }

    function clearState() {
        status = null
        profiles = []
        statusLoaded = false
        profilesLoaded = false
        statusRequestId = ""
        profilesRequestId = ""
        applyRequestId = ""
        applyTargetDeviceId = ""
        applyTargetProfileId = ""
        pendingProfileId = ""
        statusMessage = ""
        errorText = ""
        failed = false
    }

    function requestProfileSelection(profileId) {
        const target = String(profileId || "").trim()
        if (!target || busy) return
        if (blockedReason !== "") {
            errorText = blockedReason
            failed = true
            return
        }
        if (target === activeProfileId) {
            statusMessage = "El perfil \"" + profileLabel(target) + "\" ya está activo."
            errorText = ""
            failed = false
            return
        }
        if (!findProfile(target)) {
            errorText = "El perfil seleccionado ya no está disponible."
            failed = true
            return
        }
        errorText = ""
        statusMessage = ""
        failed = false
        pendingProfileId = target
        Qt.callLater(function() {
            if (page.confirming) cancelConfirmButton.forceActiveFocus()
        })
    }

    function cancelConfirmation() {
        if (!confirming) return
        pendingProfileId = ""
        statusMessage = "Cambio de perfil cancelado."
        failed = false
    }

    function confirmSelection() {
        if (!confirming || applying) return
        if (blockedReason !== "") {
            pendingProfileId = ""
            errorText = blockedReason
            failed = true
            return
        }
        const targetDeviceId = activeDeviceId
        const targetProfileId = pendingProfileId
        const payload = { device_id: targetDeviceId }
        payload[profileParamName] = targetProfileId

        errorText = ""
        statusMessage = "Aplicando perfil…"
        failed = false
        applyTargetDeviceId = targetDeviceId
        applyTargetProfileId = targetProfileId
        const id = backend.request("set_device_profile", payload)
        if (!id) {
            applyTargetDeviceId = ""
            applyTargetProfileId = ""
            pendingProfileId = ""
            errorText = "No se pudo enviar la solicitud a Dconsole."
            statusMessage = ""
            failed = true
            return
        }
        applyRequestId = id
    }

    function handleBack() {
        if (creator.editing) { if (!creator.pending) creator.close(); return true }
        if (confirming) {
            cancelConfirmation()
            return true
        }
        return false
    }

    onVisibleChanged: {
        if (visible) refresh()
        else {
            pendingProfileId = ""
            statusRequestId = ""
            profilesRequestId = ""
        }
    }

    Component.onCompleted: if (visible) refresh()

    Connections {
        target: page.backend

        function onConnectedChanged() {
            page.clearState()
            if (page.backend && page.backend.connected) {
                if (page.visible) page.refresh()
            } else {
                page.errorText = "Dconsole no está conectado."
                page.failed = true
            }
        }

        function onResponseReceived(id, action, data, error) {
            if (id === page.statusRequestId && action === "status") {
                page.statusRequestId = ""
                if (error) {
                    page.errorText = String(error)
                    page.failed = true
                } else {
                    page.applyStatus(data)
                }
                return
            }

            if (id === page.profilesRequestId && action === "list_profiles") {
                page.profilesRequestId = ""
                if (error) {
                    page.profiles = []
                    page.profilesLoaded = false
                    page.errorText = String(error)
                    page.failed = true
                } else {
                    page.profiles = page.extractProfiles(data)
                    page.profilesLoaded = true
                    if (page.confirming && !page.findProfile(page.pendingProfileId)) {
                        page.pendingProfileId = ""
                        page.errorText = "El perfil pendiente dejó de existir en Dconsole."
                        page.failed = true
                    }
                }
                return
            }

            if (id === page.applyRequestId && action === "set_device_profile") {
                const appliedDeviceId = page.applyTargetDeviceId
                const appliedProfileId = page.applyTargetProfileId
                page.applyRequestId = ""
                page.applyTargetDeviceId = ""
                page.applyTargetProfileId = ""
                page.pendingProfileId = ""

                if (error) {
                    page.statusMessage = ""
                    page.errorText = String(error)
                    page.failed = true
                } else {
                    page.errorText = ""
                    page.failed = false
                    page.statusMessage = "Perfil \"" + page.profileLabel(appliedProfileId) + "\" asignado. Actualizando estado…"
                    page.profileApplied(appliedDeviceId, appliedProfileId)
                    page.refresh()
                }
            }
        }

        function onEventReceived(topic, payload) {
            if (!page.visible || !payload) return
            if (topic === "controller.status") page.applyStatus(payload)
        }
    }

    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        clip: true
        reduceMotion: page.reduceMotion
        contentWidth: width
        contentHeight: body.implicitHeight + 36
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: body
            x: 24
            y: 20
            width: Math.max(0, parent.width - 48)
            spacing: 14

            Row {
                width: parent.width
                spacing: 12

                Controls.ActionChip {
                    visible: page.showBack
                    theme: page.theme
                    label: "Volver"
                    onTriggered: {
                        if (!page.handleBack()) page.backRequested()
                    }
                    onActiveFocusChanged: if (activeFocus) scroll.revealFocusItem(this)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, parent.width - (page.showBack ? 120 : 0))
                    text: "Perfiles de mando"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 28
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
            }

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Asigna un perfil de Dconsole al mando activo. El cambio solo se aplica tras confirmar."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
            }

            ProfileCreator {
                id: creator
                width: parent.width
                theme: page.theme
                backend: page.backend
                profiles: page.profiles
                onTextEntryRequested: function(field, value, secret) { page.textEntryRequested(field, value, secret) }
                onSaved: page.refresh()
            }

            Rectangle {
                width: parent.width
                implicitHeight: deviceSummary.implicitHeight + 24
                radius: 16
                color: page.theme.colors.surface_container

                Column {
                    id: deviceSummary
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 12
                    spacing: 4

                    Text {
                        width: parent.width
                        text: "Mando activo"
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 13
                    }
                    Text {
                        width: parent.width
                        text: !page.connected ? "Dconsole desconectado" :
                            !page.statusLoaded ? "Consultando mando activo…" :
                            page.activeDevice ? page.activeDeviceLabel : "Sin mando activo"
                        color: page.theme.colors.on_surface
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: !page.connected ? "Conecta Dconsole para leer el dispositivo y sus perfiles." :
                            !page.statusLoaded ? "" :
                            page.activeDevice
                                ? ("Perfil actual: " + (page.activeProfile ? page.activeProfile.label : (page.activeProfileId || "No informado por Dconsole")))
                                : "Conecta o selecciona un mando en Mandos."
                        visible: text.length > 0
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 14
                    }
                }
            }

            Rectangle {
                visible: !!page.errorText || !!page.blockedReason || !!page.statusMessage
                width: parent.width
                implicitHeight: feedbackText.implicitHeight + 20
                radius: 14
                color: (page.failed || !!page.errorText)
                    ? (page.theme.colors.error_container || page.theme.colors.surface_container_high)
                    : page.theme.colors.surface_container_high

                Text {
                    id: feedbackText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 12
                    wrapMode: Text.WordWrap
                    font.pixelSize: 14
                    text: page.errorText || page.statusMessage || page.blockedReason
                    color: (page.failed || !!page.errorText)
                        ? (page.theme.colors.on_error_container || page.theme.colors.error || page.theme.colors.on_surface)
                        : page.theme.colors.on_surface
                }
            }

            Text {
                visible: page.loading && !page.profilesLoaded
                width: parent.width
                text: "Consultando perfiles…"
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
            }

            Rectangle {
                visible: page.connected && !page.loading && page.profilesLoaded && page.profiles.length === 0
                width: parent.width
                implicitHeight: emptyText.implicitHeight + 24
                radius: 16
                color: page.theme.colors.surface_container_high

                Text {
                    id: emptyText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 12
                    wrapMode: Text.WordWrap
                    text: "Dconsole no informó perfiles disponibles."
                    color: page.theme.colors.on_surface_variant
                    font.pixelSize: 15
                }
            }

            Column {
                width: parent.width
                spacing: 8
                visible: page.profiles.length > 0

                Text {
                    width: parent.width
                    text: "Perfiles disponibles"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                }

                Repeater {
                    model: page.profiles

                    delegate: Rectangle {
                        id: profileRow
                        required property var modelData
                        readonly property bool isActive: page.activeProfileId !== "" && page.activeProfileId === modelData.id
                        readonly property bool isPending: page.pendingProfileId === modelData.id
                        readonly property bool gamepadFocusable: enabled

                        enabled: page.canSelectProfile
                        width: body.width
                        implicitHeight: Math.max(60, profileTextColumn.implicitHeight + 24)
                        radius: 16
                        activeFocusOnTab: true
                        opacity: enabled ? 1 : 0.6
                        color: (isActive || isPending)
                            ? page.theme.colors.primary_container
                            : (profileMouse.containsMouse && enabled
                                ? page.theme.colors.surface_container_highest
                                : page.theme.colors.surface_container_high)
                        border.width: activeFocus ? 2 : (isActive ? 1 : 0)
                        border.color: page.theme.colors.primary

                        Accessible.role: Accessible.Button
                        Accessible.name: modelData.label
                        Accessible.description: isActive ? "Perfil activo" : (modelData.description || "Asignar este perfil")
                        Accessible.onPressAction: gamepadActivate()

                        function gamepadActivate() {
                            if (enabled) page.requestProfileSelection(modelData.id)
                        }

                        onActiveFocusChanged: if (activeFocus) scroll.revealFocusItem(profileRow)

                        Column {
                            id: profileTextColumn
                            anchors.left: parent.left
                            anchors.right: stateBadge.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 16
                            anchors.rightMargin: 12
                            spacing: 2

                            Text {
                                width: parent.width
                                text: profileRow.modelData.label
                                color: (profileRow.isActive || profileRow.isPending)
                                    ? page.theme.colors.on_primary_container
                                    : page.theme.colors.on_surface
                                font.pixelSize: 17
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                visible: text.length > 0
                                text: profileRow.modelData.description
                                    || (profileRow.modelData.builtin ? "Perfil integrado" : profileRow.modelData.id)
                                color: (profileRow.isActive || profileRow.isPending)
                                    ? page.theme.colors.on_primary_container
                                    : page.theme.colors.on_surface_variant
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                            }
                        }

                        Text {
                            id: stateBadge
                            anchors.right: parent.right
                            anchors.rightMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text: profileRow.isActive ? "Activo" : (profileRow.isPending ? "Pendiente" : "›")
                            color: (profileRow.isActive || profileRow.isPending)
                                ? page.theme.colors.on_primary_container
                                : page.theme.colors.on_surface_variant
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: profileMouse
                            anchors.fill: parent
                            enabled: profileRow.enabled
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                profileRow.forceActiveFocus()
                                profileRow.gamepadActivate()
                            }
                        }

                        Keys.onPressed: function(event) {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                profileRow.gamepadActivate()
                                event.accepted = true
                            }
                        }
                    }
                }
            }

            Flow {
                width: parent.width
                spacing: 8

                Controls.ActionChip {
                    theme: page.theme
                    label: page.loading ? "Actualizando…" : "Actualizar"
                    enabled: page.connected && !page.busy
                    onTriggered: page.refresh()
                    onActiveFocusChanged: if (activeFocus) scroll.revealFocusItem(this)
                }
            }
        }
    }

    Item {
        id: confirmOverlay
        anchors.fill: parent
        visible: page.confirming
        z: 10

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(page.theme.colors.scrim, 0.65)
            MouseArea {
                anchors.fill: parent
                onClicked: if (!page.applying) page.cancelConfirmation()
            }
        }

        FocusScope {
            id: confirmPanel
            anchors.centerIn: parent
            width: Math.min(480, Math.max(240, page.width - 40))
            implicitHeight: confirmColumn.implicitHeight + 36

            Rectangle {
                anchors.fill: parent
                radius: 22
                color: page.theme.colors.surface_container_high
                border.width: 1
                border.color: page.theme.colors.outline_variant
                MouseArea { anchors.fill: parent }
            }

            Column {
                id: confirmColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                spacing: 12

                Text {
                    width: parent.width
                    text: "Confirmar cambio de perfil"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 21
                    font.weight: Font.Bold
                    wrapMode: Text.WordWrap
                }

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: "¿Asignar el perfil \"" + (page.pendingProfile ? page.pendingProfile.label : page.pendingProfileId)
                        + "\" al mando \"" + (page.activeDeviceLabel || page.activeDeviceId) + "\"?"
                    color: page.theme.colors.on_surface_variant
                    font.pixelSize: 15
                }

                Text {
                    width: parent.width
                    visible: page.activeProfileId !== ""
                    wrapMode: Text.WordWrap
                    text: "Perfil actual: " + page.profileLabel(page.activeProfileId)
                    color: page.theme.colors.on_surface_variant
                    font.pixelSize: 13
                }

                Flow {
                    width: parent.width
                    spacing: 8

                    Controls.ActionChip {
                        id: cancelConfirmButton
                        theme: page.theme
                        label: "Cancelar"
                        enabled: !page.applying
                        onTriggered: page.cancelConfirmation()
                    }

                    Controls.ActionChip {
                        theme: page.theme
                        label: page.applying ? "Aplicando…" : "Confirmar"
                        checked: true
                        enabled: !page.applying && page.connected && page.blockedReason === ""
                        onTriggered: page.confirmSelection()
                    }
                }
            }

            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape || event.key === Qt.Key_Backspace) {
                    if (!page.applying) page.cancelConfirmation()
                    event.accepted = true
                }
            }
        }
    }
}

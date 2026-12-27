pragma ComponentBehavior: Bound
import QtQuick
import "../SystemCenter"
import QtQuick.Dialogs as Dialogs
import "../../Widgets"
import "../../Services/GamepadFocus.js" as Pad
import "LibraryModel.js" as Model
import "../../Services/NavigationMotion.js" as Motion

Item {
    id: editor
    required property var theme
    property var draft: Model.assetSettings({}, null)
    property var original: ({})
    property var resetSettings: Model.assetSettings({},null)
    property bool globalMode: false
    property bool reduceMotion: false
    property int motionMs: 250
    property bool clearOverrides: false
    property bool applyDisplayToAll: false
    property string assetKind: "icon"
    property string message: ""
    signal saved(var settings)
    signal cancelled()
    function open(settings, inherited) {
        draft=Object.assign({},settings)
        resetSettings=inherited || Model.assetSettings({},null)
        clearOverrides=false
        applyDisplayToAll=false
        assetKind="icon"; message=""
        pathField.text=draft.icon
        visible=true
        Qt.callLater(function() { Pad.focus(Pad.targets(editor)[0]) })
    }
    function update(key,value) {
        const next=Object.assign({},draft)
        next[key]=value
        draft=next
    }
    function chooseKind(kind) {
        if (!commitPath()) return
        assetKind=kind
        pathField.text=draft[kind] || ""
        message=""
    }
    function commitPath() {
        const path=pathField.text.trim()
        if (path && !/^(\/|file:\/\/|https?:\/\/)/i.test(path)) {
            message="Usa una ruta absoluta o una URL HTTP(S)."
            return false
        }
        update(assetKind,path)
        message=""
        return true
    }
    function save() {
        if (commitPath()) { saved(draft); visible=false }
    }
    function cancel() { visible=false; cancelled() }
    function gamepadPress(code) {
        if (code === "BTN_EAST") { cancel(); return }
        const dirs={BTN_DPAD_LEFT:[-1,0],BTN_DPAD_RIGHT:[1,0],BTN_DPAD_UP:[0,-1],BTN_DPAD_DOWN:[0,1]}
        if (dirs[code]) {
            if (dirs[code][0] && Pad.adjust(editor,dirs[code][0])) return
            Pad.move(editor,dirs[code][0],dirs[code][1])
        } else if (code === "BTN_SOUTH") Pad.activate(editor)
    }
    visible: false
    focus: visible
    onVisibleChanged: if (visible) entrance.restart()
    ParallelAnimation {
        id: entrance
        NumberAnimation { target: panel; property: "opacity"; from: 0.55; to: 1; duration: Motion.duration("fade",editor.motionMs,editor.reduceMotion) }
        NumberAnimation { target: panelShift; property: "y"; from: editor.reduceMotion ? 0 : 12; to: 0; duration: Motion.duration("page",editor.motionMs,editor.reduceMotion); easing.type: Easing.OutCubic }
    }
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) { cancel(); event.accepted=true }
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(editor.theme.colors.scrim,0.65)
        MouseArea { anchors.fill: parent; onClicked: editor.cancel() }
    }
    Rectangle {
        id: panel
        transform: Translate { id: panelShift; y: 0 }
        anchors.centerIn: parent
        width: Math.min(640,Math.max(240,parent.width-32))
        height: Math.min(650,Math.max(180,parent.height-32))
        radius: editor.theme.tokens.shape.large
        color: editor.theme.colors.surface
        border.color: editor.theme.colors.outline_variant
        MouseArea { anchors.fill: parent }
        Text {
            x: 22; y: 18; width: parent.width-120
            text: editor.globalMode ? "Arte de la biblioteca" : "Editar arte"; color: editor.theme.colors.on_surface
            font.pixelSize: 26; font.weight: Font.Bold
        }
        ActionChip {
            anchors.right: parent.right; anchors.top: parent.top
            anchors.rightMargin: 16; anchors.topMargin: 12
            theme: editor.theme; label: "Cerrar"; onTriggered: editor.cancel()
        }
        Flickable {
            id: scroll
            x: 22; y: 68; width: parent.width-44; height: parent.height-84
            contentWidth: width; contentHeight: body.implicitHeight+12
            clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: body
                width: scroll.width; spacing: 12
                Text {
                    width: parent.width; visible: editor.globalMode
                    text: "Estos valores se aplican a todos los juegos. Usa {id} en una ruta o URL para elegir una imagen distinta por ID de Dconsole. Los ajustes individuales tienen prioridad."
                    color: editor.theme.colors.on_surface_variant
                    font.pixelSize: 16; wrapMode: Text.WordWrap
                }
                Flow {
                    width: parent.width; spacing: 8
                    Repeater {
                        model: [{id:"icon",label:"Icono"},{id:"banner",label:"Banner"},{id:"bg",label:"Fondo"}]
                        delegate: ActionChip {
                            required property var modelData
                            theme: editor.theme; label: modelData.label; checked: editor.assetKind===modelData.id
                            onTriggered: editor.chooseKind(modelData.id)
                        }
                    }
                }
                Rectangle {
                    width: parent.width
                    height: editor.assetKind==="icon" ? Math.max(110,editor.draft.iconSize+20) : 150
                    radius: 16; clip: true
                    color: editor.theme.colors.surface_container_high
                    Image {
                        id: preview
                        anchors.centerIn: parent
                        width: editor.assetKind==="icon" ? editor.draft.iconSize : parent.width
                        height: editor.assetKind==="icon" ? editor.draft.iconSize : parent.height
                        source: editor.globalMode && String(editor.draft[editor.assetKind]).includes("{id}") ? "" :
                            Model.asset(editor.draft[editor.assetKind] || editor.original[editor.assetKind])
                        fillMode: editor.draft[editor.assetKind+"Fit"]==="contain"
                            ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                        asynchronous: true
                        clip: true
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: preview.status !== Image.Ready
                        text: preview.status===Image.Error ? "No se pudo cargar la imagen" : "Vista previa"
                        color: editor.theme.colors.on_surface_variant
                    }
                }
                LabeledField {
                    id: pathField; width: parent.width; theme: editor.theme
                    label: editor.globalMode ? "Ruta o URL global · admite {id}" : "Ruta o URL · vacío usa el arte original"
                    onTextChanged: if (editor.visible) {
                        const value=text.trim()
                        if (!value || /^(\/|file:\/\/|https?:\/\/)/i.test(value)) editor.update(editor.assetKind,value)
                    }
                }
                Flow {
                    width: parent.width; spacing: 8
                    ActionChip { theme: editor.theme; label: "Elegir archivo"; onTriggered: picker.open() }
                    ActionChip {
                        theme: editor.theme; label: "Restaurar este arte"
                        onTriggered: { editor.update(editor.assetKind,""); pathField.text="" }
                    }
                }
                NumberControl {
                    visible: editor.assetKind==="icon"
                    theme: editor.theme; label: "Icono (px)"
                    value: editor.draft.iconSize; minimum: 32; maximum: 112; step: 8
                    onValueRequested: function(value) { editor.update("iconSize",value) }
                }
                Flow {
                    width: parent.width; spacing: 8
                    ActionChip {
                        theme: editor.theme; label: "Ajustar"
                        checked: editor.draft[editor.assetKind+"Fit"]==="contain"
                        onTriggered: editor.update(editor.assetKind+"Fit","contain")
                    }
                    ActionChip {
                        theme: editor.theme; label: "Llenar con recorte"
                        checked: editor.draft[editor.assetKind+"Fit"]!=="contain"
                        onTriggered: editor.update(editor.assetKind+"Fit","cover")
                    }
                }
                Text {
                    width: parent.width; visible: !!editor.message
                    text: editor.message; color: editor.theme.colors.error || editor.theme.colors.on_surface; wrapMode: Text.WordWrap
                }
                ActionChip {
                    visible: editor.globalMode
                    theme: editor.theme
                    label: "Aplicar tamaño y escalado a todos"
                    checked: editor.applyDisplayToAll
                    onTriggered: editor.applyDisplayToAll=!editor.applyDisplayToAll
                }
                ActionChip {
                    visible: editor.globalMode
                    theme: editor.theme
                    label: "Borrar personalizaciones individuales al guardar"
                    checked: editor.clearOverrides
                    onTriggered: editor.clearOverrides=!editor.clearOverrides
                }
                Flow {
                    width: parent.width; spacing: 8
                    ActionChip {
                        theme: editor.theme; label: editor.globalMode ? "Restaurar valores globales" : "Heredar valores globales"
                        onTriggered: {
                            editor.draft=Object.assign({},editor.resetSettings)
                            pathField.text=editor.draft[editor.assetKind] || ""
                        }
                    }
                    ActionChip { theme: editor.theme; label: "Guardar"; checked: true; onTriggered: editor.save() }
                    ActionChip { theme: editor.theme; label: "Cancelar"; onTriggered: editor.cancel() }
                }
            }
        }
    }
    Dialogs.FileDialog {
        id: picker
        title: "Elegir imagen"
        nameFilters: ["Imágenes (*.png *.jpg *.jpeg *.webp *.bmp *.avif)", "Todos los archivos (*)"]
        onAccepted: {
            pathField.text=selectedFile.toString()
            editor.commitPath()
        }
    }
}

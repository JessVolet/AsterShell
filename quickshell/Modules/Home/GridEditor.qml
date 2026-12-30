pragma ComponentBehavior: Bound
import QtQuick
import "../SystemCenter"
import "../../Widgets"

Item {
    id: editor
    required property var theme
    required property var layout
    required property var catalog
    required property string selectedId
    property string tab: "grid"
    property string draftAction: ""
    property string draftMaterial: "inherit"
    property string draftXray: "inherit"
    property int draftOpacity: 88
    property int draftBlur: 16
    property string errorText: ""
    readonly property var selected: layout.items.find(function(a) { return a.id === editor.selectedId }) || null
    readonly property var opts: selected ? selected.options || ({}) : ({})
    readonly property var styling: selected ? selected.style || ({}) : ({})
    signal closeRequested()
    signal gridRequested(int columns, int rows)
    signal sizeRequested(int width, int height)
    signal addRequested(string type)
    signal removeRequested()
    signal selectRequested(string id)
    signal optionsRequested(var options, var style)
    function populate() {
        draftAction = opts.action || ""
        titleField.text = opts.title || ""
        iconField.text = opts.iconUrl || ""
        bannerField.text = opts.bannerUrl || ""
        launchField.text = opts.desktopId || ""
        intervalField.text = String(opts.interval || 5)
        listField.text = (selected && selected.type === "friends" ? opts.friends || [] : opts.sources || []).join("\n")
        accentField.text = styling.accent || ""
        backgroundField.text = styling.background || ""
        radiusField.text = String(styling.radius || 26)
        draftMaterial = styling.material || "inherit"
        draftXray = typeof styling.xray === "boolean" ? (styling.xray ? "on" : "off") : "inherit"
        draftOpacity = typeof styling.opacity === "number" ? styling.opacity : 88
        draftBlur = typeof styling.blurRadius === "number" ? styling.blurRadius : 16
    }
    property bool initialized: false
    onSelectedIdChanged: if (initialized) populate()
    onVisibleChanged: if (visible && initialized) { errorText=""; populate() }
    Component.onCompleted: { initialized=true; populate() }
    function elementLabel(item) {
        const meta = catalog.find(function(m) { return m.type === item.type })
        return meta ? meta.label : item.id
    }
    function localUrl(value) {
        const s=value.trim()
        if (!s || s.startsWith("file://")) return s
        if (s.startsWith("/")) return "file://"+s.split("/").map(encodeURIComponent).join("/")
        return s
    }
    function applyOptions() {
        const options = Object.assign({},opts)
        options.action=draftAction
        options.title=titleField.text.trim()
        options.iconUrl=localUrl(iconField.text)
        if (selected && selected.type === "game") options.bannerUrl=localUrl(bannerField.text)
        options.desktopId=launchField.text.trim()
        options.interval=Math.max(1,Math.min(3600,parseInt(intervalField.text)||5))
        const lines=listField.text.split(/\n/).map(function(s) { return s.trim() }).filter(function(s) { return !!s })
        if (selected && selected.type === "friends") options.friends=lines
        else options.sources=lines.map(localUrl)
        const accent=accentField.text.trim(), bg=backgroundField.text.trim()
        if ((accent && !/^#[0-9a-fA-F]{6}$/.test(accent)) || (bg && !/^#[0-9a-fA-F]{6}$/.test(bg))) {
            errorText="Usa colores hexadecimales como #ff88aa."
            return
        }
        errorText=""
        const radius = Math.max(8,Math.min(40,parseInt(radiusField.text)||26))
        const style = Object.assign({},styling,{accent:accent,background:bg,radius:radius})
        if (draftMaterial === "inherit") {
            delete style.material
            delete style.opacity
            delete style.blurRadius
        } else {
            style.material = draftMaterial
            style.opacity = draftOpacity
            style.blurRadius = draftBlur
        }
        if (draftXray === "inherit") delete style.xray
        else style.xray = draftXray === "on"
        optionsRequested(options,style)
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(editor.theme.colors.scrim,0.55)
        MouseArea { anchors.fill: parent; onClicked: editor.closeRequested() }
    }
    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(650,parent.width-48)
        height: Math.min(650,parent.height-48)
        radius: 30
        color: editor.theme.colors.surface_container
        border.color: editor.theme.colors.outline_variant
        MouseArea { anchors.fill: parent }
        Text {
            x: 24; y: 18; text: "Configurar inicio"
            color: editor.theme.colors.on_surface; font.pixelSize: 27; font.weight: Font.DemiBold
        }
        ActionChip {
            theme: editor.theme; label: "Cerrar"
            anchors.right: parent.right; anchors.rightMargin: 22; y: 16
            onTriggered: editor.closeRequested()
        }
        Row {
            x: 24; y: 66; spacing: 8
            Repeater {
                model: [{id:"grid",label:"Cuadrícula"},{id:"element",label:"Elemento"},{id:"add",label:"Añadir"}]
                delegate: ActionChip {
                    required property var modelData
                    theme: editor.theme; label: modelData.label; checked: editor.tab === modelData.id
                    onTriggered: { editor.tab=modelData.id; editor.errorText=""; editor.populate() }
                }
            }
        }
        Rectangle { x: 24; y: 119; width: parent.width-48; height: 1; color: editor.theme.colors.outline_variant }
        Flickable {
            id: scroll
            x: 24; y: 132; width: parent.width-48; height: parent.height-158
            contentWidth: width; contentHeight: body.implicitHeight+16
            clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: body
                width: scroll.width; spacing: 12
                Text {
                    visible: editor.tab === "grid"; width: parent.width
                    text: "Define el número de columnas y filas. Si los elementos no caben, la distribución se conserva."
                    color: editor.theme.colors.on_surface_variant; font.pixelSize: 16; wrapMode: Text.WordWrap
                }
                NumberControl {
                    visible: editor.tab === "grid"; theme: editor.theme; label: "Columnas"; value: editor.layout.columns
                    onValueRequested: function(value) { editor.gridRequested(value,editor.layout.rows) }
                }
                NumberControl {
                    visible: editor.tab === "grid"; theme: editor.theme; label: "Filas"; value: editor.layout.rows
                    onValueRequested: function(value) { editor.gridRequested(editor.layout.columns,value) }
                }
                Text {
                    visible: editor.tab === "element"
                    text: editor.selected ? "Elemento seleccionado · "+editor.selected.type : "Selecciona un elemento"
                    color: editor.theme.colors.on_surface; font.pixelSize: 19; font.weight: Font.DemiBold
                }
                Flow {
                    visible: editor.tab === "element"
                    width: parent.width; spacing: 6
                    Repeater {
                        model: editor.layout.items
                        delegate: ActionChip {
                            required property var modelData
                            theme: editor.theme
                            label: modelData.options && modelData.options.title ? modelData.options.title : editor.elementLabel(modelData)
                            checked: modelData.id === editor.selectedId
                            onTriggered: editor.selectRequested(modelData.id)
                        }
                    }
                }
                Column {
                    visible: editor.tab === "element" && !!editor.selected
                    width: parent.width; spacing: 10
                    NumberControl {
                        theme: editor.theme; label: "Ancho"; value: editor.selected ? editor.selected.w : 1
                        maximum: Math.min(20,editor.layout.columns)
                        onValueRequested: function(value) { editor.sizeRequested(value,editor.selected.h) }
                    }
                    NumberControl {
                        theme: editor.theme; label: "Alto"; value: editor.selected ? editor.selected.h : 1
                        maximum: Math.min(20,editor.layout.rows)
                        onValueRequested: function(value) { editor.sizeRequested(editor.selected.w,value) }
                    }
                    Text {
                        text: "Acción al pulsar"
                        color: editor.theme.colors.on_surface_variant; font.pixelSize: 14
                    }
                    Flow {
                        width: parent.width; spacing: 6
                        Repeater {
                            model: [
                                {id:"",label:"Predeterminada"},{id:"status",label:"Control"},
                                {id:"calendar",label:"Calendario"},{id:"battery",label:"Energía"},
                                {id:"library",label:"Biblioteca"},{id:"notes",label:"Notas"},
                                {id:"configure",label:"Configurar"},{id:"launch",label:"Abrir aplicación"}
                            ]
                            delegate: ActionChip {
                                required property var modelData
                                theme: editor.theme; label: modelData.label
                                checked: editor.draftAction === modelData.id
                                onTriggered: editor.draftAction=modelData.id
                            }
                        }
                    }
                    LabeledField { id: titleField; width: parent.width; theme: editor.theme; label: "Título" }
                    LabeledField { id: iconField; width: parent.width; theme: editor.theme; label: "Icono local o URL" }
                    LabeledField {
                        id: bannerField; width: parent.width; theme: editor.theme; label: "Banner local o URL"
                        visible: !!editor.selected && editor.selected.type === "game"
                    }
                    LabeledField { id: launchField; width: parent.width; theme: editor.theme; label: "ID de aplicación (.desktop)" }
                    LabeledField { id: intervalField; width: parent.width; theme: editor.theme; label: "Intervalo en segundos"; inputHints: Qt.ImhDigitsOnly }
                    LabeledField { id: accentField; width: parent.width; theme: editor.theme; label: "Color de acento (#rrggbb)" }
                    LabeledField { id: backgroundField; width: parent.width; theme: editor.theme; label: "Fondo (#rrggbb)" }
                    LabeledField { id: radiusField; width: parent.width; theme: editor.theme; label: "Radio de esquina (8–40)"; inputHints: Qt.ImhDigitsOnly }
                    Text {
                        text: "Material de este elemento"
                        color: editor.theme.colors.on_surface
                        font.pixelSize: 18; font.weight: Font.DemiBold
                    }
                    Row {
                        spacing: 8
                        Repeater {
                            model: [{id:"inherit",label:"Predeterminado"},{id:"solid",label:"Sólido"},{id:"glass",label:"Vidrio"}]
                            delegate: ActionChip {
                                required property var modelData
                                theme: editor.theme; label: modelData.label
                                checked: editor.draftMaterial === modelData.id
                                onTriggered: editor.draftMaterial = modelData.id
                            }
                        }
                    }
                    Text {
                        text: "Xray · fuente del vidrio"
                        color: editor.theme.colors.on_surface
                        font.pixelSize: 16
                        visible: editor.draftMaterial !== "solid"
                    }
                    Row {
                        spacing: 8
                        visible: editor.draftMaterial !== "solid"
                        Repeater {
                            model: [{id:"inherit",label:"Predeterminado"},{id:"on",label:"Wallpaper"},{id:"off",label:"Normal"}]
                            delegate: ActionChip {
                                required property var modelData
                                theme: editor.theme; label: modelData.label
                                checked: editor.draftXray === modelData.id
                                onTriggered: editor.draftXray = modelData.id
                            }
                        }
                    }
                    Column {
                        width: parent.width; spacing: 4
                        visible: editor.draftMaterial === "glass"
                        Text {
                            text: "Opacidad · " + editor.draftOpacity + " %"
                            color: editor.theme.colors.on_surface; font.pixelSize: 16
                        }
                        TouchSlider {
                            width: parent.width; theme: editor.theme
                            value: editor.draftOpacity / 100
                            Accessible.name: "Opacidad del elemento"
                            onChanged: function(value) { editor.draftOpacity = Math.round(value * 100) }
                        }
                        Text {
                            text: "Desenfoque · " + editor.draftBlur + " px"
                            color: editor.theme.colors.on_surface; font.pixelSize: 16
                        }
                        TouchSlider {
                            width: parent.width; theme: editor.theme
                            value: editor.draftBlur / 64
                            Accessible.name: "Desenfoque del elemento"
                            onChanged: function(value) { editor.draftBlur = Math.round(value * 64) }
                        }
                    }
                    Text {
                        text: editor.selected && editor.selected.type === "friends" ? "Amigos, uno por línea" : "Fotos, rutas locales una por línea"
                        color: editor.theme.colors.on_surface_variant; font.pixelSize: 14
                    }
                    Rectangle {
                        width: parent.width; height: 88; radius: 12; color: editor.theme.colors.surface_container_high
                        TextEdit {
                            id: listField
                            anchors.fill: parent; anchors.margins: 10
                            color: editor.theme.colors.on_surface; font.pixelSize: 15; wrapMode: TextEdit.Wrap
                        }
                    }
                    Row {
                        spacing: 8
                        ActionChip { theme: editor.theme; label: "Aplicar propiedades"; onTriggered: editor.applyOptions() }
                        ActionChip { theme: editor.theme; label: "Eliminar"; onTriggered: editor.removeRequested() }
                    }
                }
                Flow {
                    visible: editor.tab === "add"; width: parent.width; spacing: 8
                    Repeater {
                        model: editor.catalog
                        delegate: ActionChip {
                            required property var modelData
                            theme: editor.theme; label: modelData.label
                            onTriggered: editor.addRequested(modelData.type)
                        }
                    }
                }
                Text {
                    width: parent.width; visible: editor.errorText.length > 0
                    text: editor.errorText; color: editor.theme.colors.primary
                    font.pixelSize: 15; wrapMode: Text.WordWrap
                }
            }
        }
    }
}

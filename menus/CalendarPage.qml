pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: page
    required property var theme
    signal backRequested()
    property date today: new Date()
    property date month: new Date(today.getFullYear(), today.getMonth(), 1)
    property date selected: today
    onVisibleChanged: if (visible) {
        today = new Date()
        selected = today
        month = new Date(today.getFullYear(), today.getMonth(), 1)
    }
    readonly property int offset: (month.getDay()+6)%7
    function shift(delta) {
        month = new Date(month.getFullYear(), month.getMonth()+delta, 1)
    }
    function dayAt(index) {
        return new Date(month.getFullYear(), month.getMonth(), index-offset+1)
    }
    function sameDay(a,b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
    }
    Rectangle {
        x: 24; y: 20; width: 52; height: 52; radius: 26
        readonly property bool gamepadFocusable: true
        function gamepadActivate() { page.backRequested() }
        border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.primary
        color: page.theme.colors.surface_container_high
        Text { anchors.centerIn: parent; text: "‹"; font.pixelSize: 34; color: page.theme.colors.on_surface }
        MouseArea { anchors.fill: parent; onClicked: page.backRequested() }
    }
    Text {
        x: 90; y: 26; text: "Calendario"
        font.pixelSize: 28; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
    }
    Text {
        x: 24; y: 88
        text: Qt.locale("es_ES").toString(page.month, "MMMM yyyy")
        font.pixelSize: 25; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
    }
    Row {
        x: 408; y: 80; spacing: 8
        Repeater {
            model: ["‹", "›"]
            delegate: Rectangle {
                id: arrow
                readonly property bool gamepadFocusable: true
                function gamepadActivate() { page.shift(index === 0 ? -1 : 1) }
                border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.primary
                required property string modelData
                required property int index
                width: 52; height: 48; radius: 24
                color: page.theme.colors.surface_container_high
                Text { anchors.centerIn: parent; text: arrow.modelData; font.pixelSize: 30; color: page.theme.colors.on_surface }
                MouseArea { anchors.fill: parent; onClicked: page.shift(arrow.index === 0 ? -1 : 1) }
            }
        }
    }
    Row {
        x: 24; y: 140; spacing: 0
        Repeater {
            model: ["L", "M", "X", "J", "V", "S", "D"]
            delegate: Text {
                required property string modelData
                width: 70; height: 32; text: modelData
                horizontalAlignment: Text.AlignHCenter
                color: page.theme.colors.on_surface_variant; font.pixelSize: 16
            }
        }
    }
    Grid {
        x: 24; y: 176; columns: 7
        Repeater {
            model: 42
            delegate: Item {
                id: cell
                readonly property bool gamepadFocusable: true
                function gamepadActivate() {
                    page.selected = dateValue
                    if (!inMonth) page.month = new Date(dateValue.getFullYear(), dateValue.getMonth(), 1)
                }
                required property int index
                readonly property date dateValue: page.dayAt(index)
                readonly property bool inMonth: dateValue.getMonth() === page.month.getMonth()
                readonly property bool chosen: page.sameDay(dateValue, page.selected)
                width: 70; height: 46
                Rectangle {
                    anchors.centerIn: parent; width: 42; height: 42; radius: 21
                    color: cell.chosen ? page.theme.colors.primary : "transparent"
                    border.width: cell.activeFocus || (!cell.chosen && page.sameDay(cell.dateValue, page.today)) ? 2 : 0
                    border.color: page.theme.colors.primary
                }
                Text {
                    anchors.centerIn: parent; text: cell.dateValue.getDate()
                    color: cell.chosen ? page.theme.colors.on_primary : page.theme.colors.on_surface
                    opacity: cell.inMonth || cell.chosen ? 1 : 0.4
                    font.pixelSize: 18
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        page.selected = cell.dateValue
                        if (!cell.inMonth) page.month = new Date(cell.dateValue.getFullYear(), cell.dateValue.getMonth(), 1)
                    }
                }
            }
        }
    }
    Rectangle {
        x: 24; y: 464; width: 130; height: 44; radius: 22
        readonly property bool gamepadFocusable: true
        function gamepadActivate() {
            page.today = new Date(); page.selected = page.today
            page.month = new Date(page.today.getFullYear(), page.today.getMonth(), 1)
        }
        border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.primary
        color: page.theme.colors.secondary_container
        Text { anchors.centerIn: parent; text: "Hoy"; color: page.theme.colors.on_secondary_container; font.pixelSize: 17 }
        MouseArea {
            anchors.fill: parent
            onClicked: {
                page.today = new Date()
                page.selected = page.today
                page.month = new Date(page.today.getFullYear(), page.today.getMonth(), 1)
            }
        }
    }
    Text {
        x: 166; y: 475
        text: Qt.locale("es_ES").toString(page.selected, "dddd d MMMM")
        color: page.theme.colors.on_surface_variant; font.pixelSize: 16
    }
}

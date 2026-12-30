pragma ComponentBehavior: Bound
import QtQuick
import qs.DCommon.Widgets as Dux

Item {
    id: page
    required property var theme
    signal backRequested()
    property date today: new Date()
    property date month: new Date(today.getFullYear(), today.getMonth(), 1)
    property date selected: today
    readonly property var activeLocale: Qt.locale()
    readonly property int localeFirstDay: {
        const day = Number(activeLocale.firstDayOfWeek)
        return isFinite(day) && day >= 1 && day <= 7 ? day % 7 : 1
    }
    onVisibleChanged: if (visible) {
        today = new Date()
        selected = today
        month = new Date(today.getFullYear(), today.getMonth(), 1)
    }
    function shift(delta) {
        month = new Date(month.getFullYear(), month.getMonth()+delta, 1)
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
        text: page.activeLocale.toString(page.month, "MMMM yyyy")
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
    function selectDay(date) {
        selected = date
        if (date.getMonth() !== month.getMonth())
            month = new Date(date.getFullYear(), date.getMonth(), 1)
    }
    Dux.DMonthGrid {
        id: calendar
        x: 24; y: 140
        width: Math.max(1, Math.min(490, page.width - 48))
        height: 318
        displayDate: page.month
        selectedDate: page.selected
        today: page.today
        firstDayOfWeek: page.localeFirstDay
        onDayClicked: function(date) { page.selectDay(date) }
    }
    // The shared grid handles pointer input. These targets expose its days to
    // the shell's spatial gamepad navigation without changing the grid.
    Repeater {
        model: 42
        delegate: Item {
            id: day
            required property int index
            readonly property bool gamepadFocusable: true
            function gamepadActivate() { page.selectDay(calendar.dateAt(index)) }
            x: calendar.x + (index % 7) * (calendar.cellWidth + calendar.cellGap)
            y: calendar.y + calendar.weekdayRowHeight + calendar.cellGap +
                Math.floor(index / 7) * (calendar.cellHeight + calendar.cellGap)
            width: calendar.cellWidth
            height: calendar.cellHeight
            Rectangle {
                anchors.fill: parent
                radius: calendar.cellRadius
                color: "transparent"
                border.width: day.activeFocus ? 2 : 0
                border.color: page.theme.colors.primary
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
        text: page.activeLocale.toString(page.selected, "dddd d MMMM")
        color: page.theme.colors.on_surface_variant; font.pixelSize: 16
    }
}

import QtQuick
import KraneNext

WidgetCard {
    id: root
    widgetId: "clock"

    property string timeStr: ""
    property string dateStr: ""

    function updateClock() {
        const now = new Date()
        root.timeStr = Qt.formatTime(now, configService.use24HourClock ? "HH:mm" : "h:mm AP")
        root.dateStr = Qt.formatDate(now, "dddd, MMMM d")
        // Align next tick precisely to minute boundary for low wakeups and zero lag
        const msToNextMinute = Math.max(1000, (60 - now.getSeconds()) * 1000 - now.getMilliseconds() + 50)
        clockTimer.interval = msToNextMinute
        clockTimer.restart()
    }

    Component.onCompleted: updateClock()

    Connections {
        target: configService
        function onUse24HourClockChanged() { root.updateClock() }
    }

    Timer {
        id: clockTimer
        interval: 60000
        repeat: false
        running: false
        onTriggered: root.updateClock()
    }

    Column {
        anchors.centerIn: parent
        spacing: 5

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.timeStr
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontDisplay
            font.weight: Font.Light
            lineHeight: 0.95
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.dateStr
            color: Theme.accent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            font.weight: Font.Medium
        }
    }
}

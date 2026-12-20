import QtQuick
import KraneNext

// Minimal geometric digital clock tile (small 1x1, medium 2x1, large 2x2).
WidgetCard {
    id: root
    widgetId: "clock"
    contrastSurface: true

    property string timeStr: ""
    property string dateStr: ""
    property string dayStr: ""
    property bool use24Override: false
    property bool has24Override: false

    readonly property bool effective24: has24Override ? use24Override : configService.use24HourClock
    readonly property bool isSmall: sizePreset === "small" || width < 220
    readonly property bool isLarge: sizePreset === "large" || height >= 240

    function updateClock() {
        const now = new Date()
        root.timeStr = Qt.formatTime(now, root.effective24 ? "HH:mm" : "h:mm")
        root.dayStr = Qt.formatDate(now, "dddd").toUpperCase()
        root.dateStr = Qt.formatDate(now, root.isSmall ? "MMM d" : "MMMM d")
        const msToNextMinute = Math.max(1000, (60 - now.getSeconds()) * 1000 - now.getMilliseconds() + 50)
        clockTimer.interval = msToNextMinute
        clockTimer.restart()
    }

    Component.onCompleted: updateClock()
    onEffective24Changed: updateClock()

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
        width: parent.width
        spacing: root.isSmall ? 4 : 6

        Text {
            visible: !root.isSmall
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.dayStr
            color: Theme.primary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.Bold
            font.letterSpacing: 1.4
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.timeStr
            color: Theme.tileContrastText
            font.family: Theme.fontFamily
            font.pixelSize: root.isSmall ? Math.round(Theme.fontDisplay * 0.78) : (root.isLarge ? Math.round(Theme.fontDisplay * 1.45) : Math.round(Theme.fontDisplay * 1.15))
            font.weight: Font.Bold
            lineHeight: 0.92
        }

        Rectangle {
            visible: root.isLarge
            anchors.horizontalCenter: parent.horizontalCenter
            width: 32
            height: 3
            radius: 1.5
            color: Theme.primary
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.dateStr
            color: Theme.tileContrastSub
            font.family: Theme.fontFamily
            font.pixelSize: root.isSmall ? Theme.fontXs : Theme.fontSm
            font.weight: Font.Medium
        }
    }
}

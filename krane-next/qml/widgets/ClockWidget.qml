import QtQuick
import KraneNext

Rectangle {
    id: root
    property string widgetId: "clock"
    property bool editMode: false
    signal movedTo(real px, real py)

    width: 248
    height: 112
    radius: Theme.radiusXl
    color: Theme.bgWidget
    border.width: editMode ? 2 : 1
    border.color: editMode ? Theme.primary : Theme.borderSubtle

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
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.timeStr
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: 44
            font.weight: Font.Light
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

    MouseArea {
        anchors.fill: parent
        enabled: root.editMode
        cursorShape: root.editMode ? Qt.SizeAllCursor : Qt.ArrowCursor
        drag.target: root
        onReleased: root.movedTo(root.x, root.y)
    }
}

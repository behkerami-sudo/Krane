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

    property string timeStr: Qt.formatTime(new Date(), configService.use24HourClock ? "HH:mm" : "h:mm")
    property string dateStr: Qt.formatDate(new Date(), "dddd, MMMM d")

    Timer {
        interval: 10000
        repeat: true
        running: true
        onTriggered: {
            const now = new Date()
            root.timeStr = Qt.formatTime(now, configService.use24HourClock ? "HH:mm" : "h:mm")
            root.dateStr = Qt.formatDate(now, "dddd, MMMM d")
        }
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

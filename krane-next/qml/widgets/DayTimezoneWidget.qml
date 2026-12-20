import QtQuick
import KraneNext

// Reference D5: White square showing dot-matrix weekday (TUESDAY) and GMT timezone offset (GMT+1).
RefTile {
    id: root
    widgetId: "day_timezone"
    sizePreset: "small"
    shape: "rect"
    tone: "light"
    contentPadding: 14

    property string weekdayText: "TUESDAY"
    property string tzText: "GMT+1"

    function syncDate() {
        const now = new Date()
        root.weekdayText = Qt.formatDate(now, "dddd").toUpperCase()
        const offsetMin = -now.getTimezoneOffset()
        const sign = offsetMin >= 0 ? "+" : "-"
        const hrs = Math.floor(Math.abs(offsetMin) / 60)
        root.tzText = "GMT" + sign + hrs
    }

    Component.onCompleted: syncDate()

    Timer {
        interval: 60000
        repeat: true
        running: root.visible
        onTriggered: root.syncDate()
    }

    Item {
        anchors.fill: parent

        DotMatrixText {
            anchors.top: parent.top
            anchors.left: parent.left
            text: root.weekdayText.slice(0, 9)
            dotColor: "#3D4047"
            dotSize: 1.65
            dotStep: 2.35
            thinFont: true
        }

        DotMatrixText {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            text: root.tzText
            dotColor: "#151618"
            dotSize: 2.7
            dotStep: 3.65
        }
    }
}

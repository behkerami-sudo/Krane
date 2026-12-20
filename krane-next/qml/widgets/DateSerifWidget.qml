import QtQuick
import KraneNext

// Reference H4: White rounded square with giant bold serif date numeral (29).
RefTile {
    id: root
    widgetId: "date_serif"
    sizePreset: "small"
    shape: "rect"
    tone: "light"
    contentPadding: 8

    property int todayNum: 29

    function syncDay() {
        root.todayNum = new Date().getDate()
    }

    Component.onCompleted: syncDay()

    Timer {
        interval: 60000
        repeat: true
        running: root.visible
        onTriggered: root.syncDay()
    }

    Text {
        anchors.centerIn: parent
        text: String(root.todayNum)
        color: "#151618"
        font.family: "Noto Serif"
        font.pixelSize: Math.round(Math.min(root.width, root.height) * 0.62)
        font.weight: Font.Normal
        lineHeight: 0.9
    }
}

import QtQuick
import KraneNext

// Reference F3: White circular recording/stopwatch timer with pulsing red dot (00:00:05).
RefTile {
    id: root
    widgetId: "timer_circle"
    sizePreset: "small"
    shape: "circle"
    tone: "light"
    pressedFeedback: tap.pressed

    property int elapsedSec: 5
    property bool running: false

    function formatTimer(sec) {
        const h = Math.floor(sec / 3600)
        const m = Math.floor((sec % 3600) / 60)
        const s = sec % 60
        return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
    }

    MouseArea {
        id: tap
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                root.running = false
                root.elapsedSec = 0
            } else {
                root.running = !root.running
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: root.elapsedSec += 1
    }

    Row {
        anchors.centerIn: parent
        spacing: 7

        Rectangle {
            width: 8
            height: 8
            radius: 4
            color: "#D71921"
            opacity: root.running ? (root.elapsedSec % 2 === 0 ? 1.0 : 0.45) : 1.0
            anchors.verticalCenter: parent.verticalCenter
            Behavior on opacity { NumberAnimation { duration: Theme.windowDragging ? 0 : 180 } }
        }

        Text {
            text: root.formatTimer(root.elapsedSec)
            color: "#1F2126"
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.weight: Font.Normal
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}

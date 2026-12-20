import QtQuick
import KraneNext

// Reference C1: White square displaying dot-matrix step count and streak.
RefTile {
    id: root
    widgetId: "steps_streak"
    sizePreset: "small"
    shape: "rect"
    tone: "light"
    contentPadding: 14
    pressedFeedback: tap.pressed

    property int stepsCount: 5543
    property int streakDays: 3

    function formattedSteps() {
        return root.stepsCount.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ",")
    }

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: root.stepsCount += 100
    }

    Column {
        anchors.fill: parent
        spacing: 6

        Text {
            text: "TOTAL STEPS"
            color: "#8D9098"
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.weight: Font.Medium
            font.letterSpacing: 0.6
        }

        DotMatrixText {
            text: root.formattedSteps()
            dotColor: "#151618"
            dotSize: 2.35
            dotStep: 3.15
            thinFont: true
        }

        Item { width: 1; height: 6 }

        Text {
            text: "STREAK"
            color: "#8D9098"
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.weight: Font.Medium
            font.letterSpacing: 0.6
        }

        DotMatrixText {
            text: root.streakDays + " DAYS"
            dotColor: "#151618"
            dotSize: 2.15
            dotStep: 2.95
            thinFont: true
        }
    }
}

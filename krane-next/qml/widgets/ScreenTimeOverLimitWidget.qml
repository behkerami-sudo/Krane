import QtQuick
import KraneNext

// Reference H1: Solid red square showing over-limit minutes and dot-matrix cumulative time.
RefTile {
    id: root
    widgetId: "screentime_overlimit"
    sizePreset: "small"
    shape: "rect"
    tone: "red"
    contentPadding: 14

    property string overText: "30m"
    property string totalDotText: "16H 32M"

    Column {
        anchors.fill: parent

        Text {
            text: root.overText
            color: "#FFFFFF"
            font.family: Theme.fontFamily
            font.pixelSize: 16
            font.weight: Font.Normal
        }

        Text {
            text: "OVER LIMIT"
            color: "#FFD4D6"
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.weight: Font.Medium
            font.letterSpacing: 0.6
        }

        Item { width: 1; height: Math.max(24, root.height - 102) }

        DotMatrixText {
            text: root.totalDotText
            dotColor: "#FFFFFF"
            dotSize: 2.0
            dotStep: 2.75
            thinFont: true
        }
    }
}

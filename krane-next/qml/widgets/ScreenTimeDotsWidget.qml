import QtQuick
import KraneNext

// Reference D1: Dark square with 14x3 white/red dot-matrix bar and total screen time (6H 20).
RefTile {
    id: root
    widgetId: "screentime_dots"
    sizePreset: "small"
    shape: "rect"
    tone: "dark"
    contentPadding: 14

    readonly property string timeDisplay: {
        const up = sysStats.uptimeText || ""
        const hMatch = up.match(/(\d+)\s*h/)
        const mMatch = up.match(/(\d+)\s*m/)
        if (hMatch || mMatch) {
            return (hMatch ? hMatch[1] : "0") + "H " + (mMatch ? mMatch[1] : "00")
        }
        return "6H 20"
    }

    readonly property int totalCols: 14
    readonly property int whiteCols: 10

    Column {
        anchors.fill: parent
        spacing: 0

        // 14x3 dot matrix bar (first 10 white, remaining 4 red over-limit)
        Grid {
            width: parent.width
            columns: root.totalCols
            columnSpacing: Math.max(2, Math.floor((parent.width - root.totalCols * 6) / (root.totalCols - 1)))
            rowSpacing: 3

            Repeater {
                model: root.totalCols * 3
                delegate: Rectangle {
                    required property int index
                    readonly property int col: index % root.totalCols
                    width: 6
                    height: 6
                    radius: 3
                    color: col < root.whiteCols ? "#FFFFFF" : "#D71921"
                }
            }
        }

        Item { width: 1; height: Math.max(18, root.height - 114) }

        Row {
            spacing: 2
            Text {
                text: root.timeDisplay.split(" ")[0].replace("H", "")
                color: "#FFFFFF"
                font.family: Theme.fontFamily
                font.pixelSize: 28
                font.weight: Font.Light
                anchors.baseline: unitH.baseline
            }
            Text {
                id: unitH
                text: "H"
                color: "#FFFFFF"
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.Normal
            }
            Item { width: 4; height: 1 }
            Text {
                text: root.timeDisplay.split(" ")[1] || "20"
                color: "#FFFFFF"
                font.family: Theme.fontFamily
                font.pixelSize: 28
                font.weight: Font.Light
                anchors.baseline: unitH.baseline
            }
        }

        Text {
            text: "TOTAL TIME"
            color: "#7C8088"
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.weight: Font.Medium
            font.letterSpacing: 0.6
        }
    }
}

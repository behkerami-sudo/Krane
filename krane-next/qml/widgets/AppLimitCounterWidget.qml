import QtQuick
import KraneNext

// Reference B2: Dark rounded square with red upward arrow and 40 MIN OVER LIMIT counter.
RefTile {
    id: root
    widgetId: "app_limit_counter"
    sizePreset: "small"
    shape: "rect"
    tone: "dark"
    contentPadding: 14

    property int overMinutes: 40

    Column {
        anchors.fill: parent

        GlyphIcon {
            name: "arrow-up"
            iconColor: "#D71921"
            size: 28
            strokeWidth: 1.9
        }

        Item { width: 1; height: Math.max(20, root.height - 108) }

        Row {
            spacing: 4
            Text {
                id: numTxt
                text: String(root.overMinutes)
                color: "#FFFFFF"
                font.family: Theme.fontFamily
                font.pixelSize: 28
                font.weight: Font.Light
            }
            Text {
                text: "MIN"
                color: "#E4E6EB"
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.Normal
                anchors.baseline: numTxt.baseline
            }
        }

        Text {
            text: "OVER LIMIT"
            color: "#7E828B"
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.weight: Font.Medium
            font.letterSpacing: 0.6
        }
    }
}

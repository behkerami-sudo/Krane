import QtQuick
import KraneNext

// Reference F5: Dark circular Compass with red N label, muted W/E/S, and white dot-matrix arrow.
RefTile {
    id: root
    widgetId: "compass"
    sizePreset: "small"
    shape: "circle"
    tone: "dark"
    contentPadding: 12

    Item {
        anchors.fill: parent

        Text {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            text: "N"
            color: "#D71921"
            font.family: Theme.fontFamily
            font.pixelSize: 10
            font.weight: Font.DemiBold
        }
        Text {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            text: "S"
            color: "#8E929B"
            font.family: Theme.fontFamily
            font.pixelSize: 10
            font.weight: Font.Medium
        }
        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "W"
            color: "#8E929B"
            font.family: Theme.fontFamily
            font.pixelSize: 10
            font.weight: Font.Medium
        }
        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "E"
            color: "#8E929B"
            font.family: Theme.fontFamily
            font.pixelSize: 10
            font.weight: Font.Medium
        }

        DotMatrixGlyph {
            anchors.centerIn: parent
            kind: "compass-arrow"
            dotColor: "#FFFFFF"
            size: Math.round(Math.min(root.width, root.height) * 0.42)
        }
    }
}

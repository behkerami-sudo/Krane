import QtQuick
import KraneNext

// Reference G5: Dark circular Screen recorder toggle tile.
RefTile {
    id: root
    widgetId: "screen_recorder"
    sizePreset: "small"
    shape: "circle"
    tone: "dark"
    pressedFeedback: tap.pressed

    property bool active: false

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: root.active = !root.active
    }

    Column {
        anchors.centerIn: parent
        spacing: 8

        GlyphIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: "record"
            iconColor: root.active ? "#D71921" : "#FFFFFF"
            size: 26
            strokeWidth: 1.7
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            horizontalAlignment: Text.AlignHCenter
            text: root.active ? "Recording…" : "Screen\nrecorder"
            color: "#D8DBE2"
            font.family: Theme.fontFamily
            font.pixelSize: 11
            lineHeight: 1.1
        }
    }
}

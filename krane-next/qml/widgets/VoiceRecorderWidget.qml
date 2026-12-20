import QtQuick
import KraneNext

// Reference B3: Solid red circular REC voice recorder badge.
RefTile {
    id: root
    widgetId: "voice_recorder"
    sizePreset: "small"
    shape: "circle"
    tone: "red"
    pressedFeedback: tap.pressed

    property bool recording: false

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: root.recording = !root.recording
    }

    Text {
        anchors.centerIn: parent
        text: root.recording ? "● REC" : "REC"
        color: "#FFFFFF"
        font.family: Theme.fontFamily
        font.pixelSize: 13
        font.weight: Font.Medium
        font.letterSpacing: 0.8
    }
}

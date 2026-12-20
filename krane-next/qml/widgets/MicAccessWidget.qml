import QtQuick
import KraneNext

// Reference C6: Solid red circular Mic access privacy toggle wired to audioService mute.
RefTile {
    id: root
    widgetId: "mic_access"
    sizePreset: "small"
    shape: "circle"
    tone: "red"
    pressedFeedback: tap.pressed

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: if (audioService.available) audioService.toggleMute()
    }

    Column {
        anchors.centerIn: parent
        spacing: 7

        GlyphIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: "mic-off"
            iconColor: "#FFFFFF"
            size: 24
            strokeWidth: 1.7
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            horizontalAlignment: Text.AlignHCenter
            text: "Mic\naccess"
            color: "#FFE4E6"
            font.family: Theme.fontFamily
            font.pixelSize: 11
            lineHeight: 1.12
        }
    }
}

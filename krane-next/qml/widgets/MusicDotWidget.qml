import QtQuick
import KraneNext

// Reference E1: Dark square music player with dotted music note tile, Spotify badge, and track title.
RefTile {
    id: root
    widgetId: "music_dot"
    sizePreset: "small"
    shape: "rect"
    tone: "dark"
    contentPadding: 14
    pressedFeedback: tap.pressed

    readonly property string trackLabel: {
        if (mprisService.hasPlayer && mprisService.title.length > 0) {
            return mprisService.artist.length > 0
                ? (mprisService.artist + " - " + mprisService.title)
                : mprisService.title
        }
        return "Jim Hall - Concierto"
    }

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (mprisService.hasPlayer) mprisService.playPause()
            else appIndex.launchCommand("spotify")
        }
    }

    Item {
        anchors.fill: parent

        // Dotted album note frame
        Rectangle {
            id: artBox
            x: 0
            y: 0
            width: Math.round(parent.width * 0.56)
            height: width
            radius: 14
            color: "#3A3B40"
            clip: true

            Image {
                anchors.fill: parent
                visible: mprisService.artUrl.length > 0
                source: mprisService.artUrl
                fillMode: Image.PreserveAspectCrop
            }

            DotMatrixGlyph {
                visible: mprisService.artUrl.length === 0
                anchors.centerIn: parent
                kind: "music-note"
                dotColor: "#FFFFFF"
                size: Math.round(parent.width * 0.62)
            }
        }

        // Top-right white circular streaming icon badge
        GlyphIcon {
            anchors.top: parent.top
            anchors.right: parent.right
            name: "spotify"
            iconColor: "#FFFFFF"
            accentColor: "#1B1B1D"
            size: 24
        }

        // Vertical 2-dot pager indicator on right
        Column {
            anchors.right: parent.right
            anchors.verticalCenter: artBox.verticalCenter
            anchors.rightMargin: 2
            spacing: 4

            Rectangle { width: 3.5; height: 3.5; radius: 1.75; color: "#787B83" }
            Rectangle { width: 3.5; height: 3.5; radius: 1.75; color: "#FFFFFF" }
        }

        // Bottom track title + thin underline
        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 4

            Text {
                width: parent.width
                text: root.trackLabel
                color: "#EAECEF"
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Rectangle {
                width: parent.width
                height: 2
                radius: 1
                color: "#3B3D42"

                Rectangle {
                    width: mprisService.playing ? parent.width * 0.55 : parent.width * 0.35
                    height: parent.height
                    radius: 1
                    color: "#FFFFFF"
                }
            }
        }
    }
}

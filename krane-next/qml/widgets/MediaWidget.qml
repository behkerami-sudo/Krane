import QtQuick
import KraneNext

Rectangle {
    id: root
    property string widgetId: "media"
    property bool editMode: false
    signal movedTo(real px, real py)

    width: 248
    height: 88
    radius: Theme.radiusXl
    color: Theme.bgWidget
    border.width: editMode ? 2 : 1
    border.color: editMode ? Theme.primary : Theme.borderSubtle

    Row {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        Rectangle {
            width: 50
            height: 50
            radius: Theme.radiusMd
            color: "#22FFFFFF"
            clip: true
            anchors.verticalCenter: parent.verticalCenter

            Image {
                visible: mprisService.artUrl.length > 0
                anchors.fill: parent
                source: mprisService.artUrl
                fillMode: Image.PreserveAspectCrop
            }

            AppIcon {
                visible: mprisService.artUrl.length === 0
                anchors.centerIn: parent
                iconName: "multimedia-player"
                size: 24
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 60
            spacing: 2

            Text {
                width: parent.width
                text: mprisService.hasPlayer
                    ? (mprisService.title.length > 0 ? mprisService.title : mprisService.playerName)
                    : "No media playing"
                color: mprisService.hasPlayer ? Theme.textPrimary : Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: mprisService.hasPlayer
                    ? (mprisService.artist.length > 0 ? mprisService.artist : mprisService.playbackStatus)
                    : "MPRIS ready"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                elide: Text.ElideRight
            }

            Row {
                visible: mprisService.hasPlayer
                spacing: 4
                ActionButton {
                    glyph: "⏮"
                    iconSize: 13
                    implicitHeight: 22
                    horizontalPadding: 6
                    onClicked: mprisService.previous()
                }
                ActionButton {
                    glyph: mprisService.playing ? "⏸" : "▶"
                    iconSize: 13
                    implicitHeight: 22
                    horizontalPadding: 6
                    active: true
                    onClicked: mprisService.playPause()
                }
                ActionButton {
                    glyph: "⏭"
                    iconSize: 13
                    implicitHeight: 22
                    horizontalPadding: 6
                    onClicked: mprisService.next()
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.editMode
        cursorShape: root.editMode ? Qt.SizeAllCursor : Qt.ArrowCursor
        drag.target: root
        onReleased: root.movedTo(root.x, root.y)
    }
}

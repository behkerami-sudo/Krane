import QtQuick
import KraneNext

WidgetCard {
    id: root
    widgetId: "media"

    Column {
        anchors.fill: parent
        spacing: 10

        // Consistent widget header row
        Row {
            width: parent.width

            Text {
                text: "NOW PLAYING"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Bold
                font.letterSpacing: 1
                width: parent.width - 78
            }

            Text {
                visible: mprisService.hasPlayer
                text: mprisService.playing ? "Playing" : "Paused"
                color: mprisService.playing ? Theme.primary : Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Medium
                horizontalAlignment: Text.AlignRight
                width: 78
            }
        }

        // Main media row: artwork + track metadata
        Row {
            width: parent.width
            spacing: 12

            Rectangle {
                width: 56
                height: 56
                radius: Theme.radiusMd
                color: Theme.bgControl
                border.width: 1
                border.color: Theme.borderSubtle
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
                    size: Theme.iconLg
                    opacity: mprisService.hasPlayer ? 0.95 : 0.65
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 68
                spacing: 3

                Text {
                    width: parent.width
                    text: mprisService.hasPlayer
                        ? (mprisService.title.length > 0 ? mprisService.title : mprisService.playerName)
                        : "Nothing playing"
                    color: mprisService.hasPlayer ? Theme.textPrimary : Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: mprisService.hasPlayer
                        ? (mprisService.artist.length > 0 ? mprisService.artist : mprisService.playerName)
                        : "Start music to control playback"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    elide: Text.ElideRight
                }

                Row {
                    visible: mprisService.hasPlayer
                    spacing: 6
                    topPadding: 3

                    ActionButton {
                        glyph: "⏮"
                        iconSize: 16
                        implicitHeight: 30
                        horizontalPadding: 9
                        onClicked: mprisService.previous()
                    }
                    ActionButton {
                        glyph: mprisService.playing ? "⏸" : "▶"
                        iconSize: 16
                        implicitHeight: 30
                        horizontalPadding: 10
                        active: true
                        onClicked: mprisService.playPause()
                    }
                    ActionButton {
                        glyph: "⏭"
                        iconSize: 16
                        implicitHeight: 30
                        horizontalPadding: 9
                        onClicked: mprisService.next()
                    }
                }
            }
        }
    }
}

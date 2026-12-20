import QtQuick
import KraneNext

// Flat Material geometric Now Playing tile (small 1x1, medium 2x1, large 2x2).
WidgetCard {
    id: root
    widgetId: "media"

    readonly property bool isSmall: sizePreset === "small" || width < 220
    readonly property bool isLarge: sizePreset === "large" || height >= 240

    Column {
        anchors.fill: parent
        spacing: root.isLarge ? 14 : 10

        Row {
            width: parent.width

            Text {
                text: "MEDIA"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Bold
                font.letterSpacing: 1.1
                width: root.isSmall ? parent.width : (parent.width - 78)
            }

            Text {
                visible: !root.isSmall && mprisService.hasPlayer
                text: mprisService.playing ? "PLAYING" : "PAUSED"
                color: mprisService.playing ? Theme.primary : Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: Font.Bold
                horizontalAlignment: Text.AlignRight
                width: 78
            }
        }

        // Small (1x1): centered play/pause tile
        Column {
            visible: root.isSmall
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            ActionButton {
                anchors.horizontalCenter: parent.horizontalCenter
                glyph: mprisService.playing ? "⏸" : "▶"
                iconSize: 22
                implicitHeight: 46
                horizontalPadding: 18
                active: mprisService.hasPlayer
                onClicked: if (mprisService.hasPlayer) mprisService.playPause()
            }
            Text {
                width: root.width - Theme.widgetPadding * 2
                horizontalAlignment: Text.AlignHCenter
                text: mprisService.hasPlayer ? (mprisService.title || mprisService.playerName) : "No media"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                elide: Text.ElideRight
            }
        }

        // Medium (2x1) & Large (2x2): artwork + metadata + playback buttons
        Row {
            visible: !root.isSmall
            width: parent.width
            spacing: 12

            Rectangle {
                width: root.isLarge ? 92 : 62
                height: root.isLarge ? 92 : 62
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
                    size: root.isLarge ? 36 : Theme.iconLg
                    opacity: mprisService.hasPlayer ? 0.95 : 0.55
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - (root.isLarge ? 104 : 74)
                spacing: 3

                Text {
                    width: parent.width
                    text: mprisService.hasPlayer
                        ? (mprisService.title.length > 0 ? mprisService.title : mprisService.playerName)
                        : "Nothing playing"
                    color: mprisService.hasPlayer ? Theme.textPrimary : Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: root.isLarge ? Theme.fontLg : Theme.fontMd
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: mprisService.hasPlayer
                        ? (mprisService.artist.length > 0 ? mprisService.artist : mprisService.playerName)
                        : "Start audio to control playback"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    elide: Text.ElideRight
                }

                Row {
                    visible: mprisService.hasPlayer
                    spacing: 6
                    topPadding: 4

                    ActionButton {
                        glyph: "⏮"
                        iconSize: 16
                        implicitHeight: 34
                        horizontalPadding: 10
                        onClicked: mprisService.previous()
                    }
                    ActionButton {
                        glyph: mprisService.playing ? "⏸" : "▶"
                        iconSize: 16
                        implicitHeight: 34
                        horizontalPadding: 12
                        active: true
                        onClicked: mprisService.playPause()
                    }
                    ActionButton {
                        glyph: "⏭"
                        iconSize: 16
                        implicitHeight: 34
                        horizontalPadding: 10
                        onClicked: mprisService.next()
                    }
                }
            }
        }
    }
}

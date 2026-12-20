import QtQuick
import KraneNext

// Reference A1: White circular High/Low temperature widget (^ 15° / v 7°).
RefTile {
    id: root
    widgetId: "weather_hilo"
    sizePreset: "small"
    shape: "circle"
    tone: "light"
    pressedFeedback: tap.pressed

    readonly property int hiTemp: weatherService.hasData ? weatherService.displayHigh : 15
    readonly property int loTemp: weatherService.hasData ? weatherService.displayLow : 7

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: shellState.openSettings("weather")
    }

    Column {
        anchors.centerIn: parent
        spacing: Math.max(4, Math.round(root.height * 0.05))

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.max(5, Math.round(root.height * 0.045))

            GlyphIcon {
                name: "chevron-up"
                iconColor: root.fgPrimary
                size: Math.round(Math.min(root.width, root.height) * 0.13)
                strokeWidth: 1.7
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: root.hiTemp + "°"
                color: root.fgPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(Math.min(root.width, root.height) * 0.21)
                font.weight: Font.Light
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.max(5, Math.round(root.height * 0.045))

            GlyphIcon {
                name: "chevron-down"
                iconColor: root.fgPrimary
                size: Math.round(Math.min(root.width, root.height) * 0.13)
                strokeWidth: 1.7
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: root.loTemp + "°"
                color: root.fgPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(Math.min(root.width, root.height) * 0.21)
                font.weight: Font.Light
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}

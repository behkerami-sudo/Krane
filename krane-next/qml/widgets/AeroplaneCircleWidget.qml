import QtQuick
import KraneNext

// Reference H3: White circular Aeroplane mode toggle wired to networkService.
RefTile {
    id: root
    widgetId: "aeroplane_circle"
    sizePreset: "small"
    shape: "circle"
    tone: "light"
    pressedFeedback: tap.pressed

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode && networkService.available
        cursorShape: Qt.PointingHandCursor
        onClicked: networkService.toggleWifi()
    }

    Column {
        anchors.centerIn: parent
        spacing: 7

        GlyphIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: "airplane"
            iconColor: networkService.wifiEnabled ? "#151618" : "#D71921"
            size: 26
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            horizontalAlignment: Text.AlignHCenter
            text: "Aeroplane\nmode"
            color: "#4B4F57"
            font.family: Theme.fontFamily
            font.pixelSize: 11
            lineHeight: 1.12
        }
    }
}

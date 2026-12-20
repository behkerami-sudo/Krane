import QtQuick
import KraneNext

// Reference G2: Dark circular Auto Rotate toggle wired to displayService.
RefTile {
    id: root
    widgetId: "auto_rotate_circle"
    sizePreset: "small"
    shape: "circle"
    tone: displayService.autoRotate ? "dark" : "dark"
    pressedFeedback: tap.pressed

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode && displayService.available
        cursorShape: Qt.PointingHandCursor
        onClicked: displayService.toggleAutoRotate()
    }

    Column {
        anchors.centerIn: parent
        spacing: 8

        GlyphIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: "rotate"
            iconColor: displayService.autoRotate ? "#FFFFFF" : "#D5D8E0"
            size: 24
            strokeWidth: 1.7
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Auto Rotate"
            color: displayService.autoRotate ? "#FFFFFF" : "#D5D8E0"
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.weight: Font.Normal
        }

        Rectangle {
            visible: displayService.autoRotate
            anchors.horizontalCenter: parent.horizontalCenter
            width: 5; height: 5; radius: 2.5
            color: "#D71921"
        }
    }
}

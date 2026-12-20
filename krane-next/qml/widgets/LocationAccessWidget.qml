import QtQuick
import KraneNext

// Reference A5 (white) & I4 (red): Circular Location access privacy toggle.
RefTile {
    id: root
    widgetId: "location_access"
    sizePreset: "small"
    shape: "circle"
    tone: blocked ? "red" : "light"
    pressedFeedback: tap.pressed

    property bool blocked: false

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: root.blocked = !root.blocked
    }

    Column {
        anchors.centerIn: parent
        spacing: 7

        GlyphIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: root.blocked ? "location-off" : "location"
            iconColor: root.blocked ? "#FFFFFF" : "#151618"
            size: 25
            strokeWidth: 1.7
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            horizontalAlignment: Text.AlignHCenter
            text: "Location\naccess"
            color: root.blocked ? "#FFE4E6" : "#40444C"
            font.family: Theme.fontFamily
            font.pixelSize: 11
            lineHeight: 1.12
        }
    }
}

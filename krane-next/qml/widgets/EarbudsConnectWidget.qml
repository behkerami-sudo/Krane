import QtQuick
import KraneNext

// Reference B4: White rounded square showing wireless earbuds and dot-matrix CONNECT button.
RefTile {
    id: root
    widgetId: "earbuds_connect"
    sizePreset: "small"
    shape: "rect"
    tone: "light"
    contentPadding: 12
    pressedFeedback: tap.pressed

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (!bluetoothService.powered && bluetoothService.available) {
                bluetoothService.togglePower()
            } else {
                shellState.togglePopup("control-center")
            }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 8

        DotMatrixGlyph {
            anchors.horizontalCenter: parent.horizontalCenter
            kind: "earbuds"
            size: Math.round(Math.min(root.width, root.height) * 0.56)
        }

        DotMatrixText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: bluetoothService.powered ? "CONNECTED" : "CONNECT"
            dotColor: "#25262A"
            dotSize: 1.65
            dotStep: 2.35
            thinFont: true
        }
    }
}

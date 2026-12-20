import QtQuick
import KraneNext

// Reference I1: Dark rounded square with dot-matrix PAIR NEW DEVICE label.
RefTile {
    id: root
    widgetId: "pair_device"
    sizePreset: "small"
    shape: "rect"
    tone: "dark"
    contentPadding: 14
    pressedFeedback: tap.pressed

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: shellState.togglePopup("control-center")
    }

    DotMatrixText {
        anchors.centerIn: parent
        text: "PAIR\nNEW DEVICE"
        align: Text.AlignHCenter
        dotColor: "#DCDFE6"
        dotSize: 1.85
        dotStep: 2.55
        lineGap: 3
        thinFont: true
    }
}

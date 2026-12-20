import QtQuick
import KraneNext

// Reference E6: Dark square Power Profile tile (BALANCED) with clean radial gauge arc.
RefTile {
    id: root
    widgetId: "power_profile"
    sizePreset: "small"
    shape: "rect"
    tone: "dark"
    contentPadding: 14
    pressedFeedback: tap.pressed

    readonly property var modes: ["ECO", "BALANCED", "PERFORMANCE"]
    property int modeIdx: 1

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.modeIdx = (root.modeIdx + 1) % root.modes.length
            gaugeCanvas.requestPaint()
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 22

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.modes[root.modeIdx]
            color: "#D7DAE2"
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.weight: Font.Normal
            font.letterSpacing: 1.1
        }

        Canvas {
            id: gaugeCanvas
            anchors.horizontalCenter: parent.horizontalCenter
            width: 48
            height: 30
            renderStrategy: Canvas.Cooperative
            antialiasing: true

            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                const cx = width / 2
                const cy = height - 4
                const rad = 16

                // Base semicircular arc
                ctx.beginPath()
                ctx.arc(cx, cy, rad, Math.PI * 0.9, Math.PI * 2.1)
                ctx.strokeStyle = "#FFFFFF"
                ctx.lineWidth = 4.6
                ctx.lineCap = "round"
                ctx.stroke()

                // Small inner needle dot aligned with mode
                const ang = root.modeIdx === 0 ? Math.PI * 1.15 : (root.modeIdx === 2 ? Math.PI * 1.85 : Math.PI * 1.5)
                ctx.beginPath()
                ctx.arc(cx + Math.cos(ang) * 4, cy + Math.sin(ang) * 4, 3.2, 0, Math.PI * 2)
                ctx.fillStyle = "#D71921"
                ctx.fill()
            }
        }
    }
}

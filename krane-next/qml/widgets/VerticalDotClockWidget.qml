import QtQuick
import KraneNext

// Reference E4: Vertical dark dot-matrix clock pill (22/10) paired with Auto Rotate tile and red DND circle.
RefTile {
    id: root
    widgetId: "vertical_dot_clock"
    sizePreset: "small"
    shape: "cluster"
    tone: "dark"

    property string hhText: "22"
    property string mmText: "10"

    function syncTime() {
        const now = new Date()
        const h = configService.use24HourClock ? now.getHours() : (now.getHours() % 12 || 12)
        root.hhText = (h < 10 ? "0" : "") + h
        const m = now.getMinutes()
        root.mmText = (m < 10 ? "0" : "") + m
        const ms = Math.max(1000, (60 - now.getSeconds()) * 1000 + 50)
        tick.interval = ms
        tick.restart()
    }

    Component.onCompleted: syncTime()

    Timer { id: tick; interval: 60000; repeat: false; onTriggered: root.syncTime() }

    readonly property int gap: 12
    readonly property int colW: Math.floor((width - gap) / 2)
    readonly property int subH: Math.floor((height - gap) / 2)

    // Left vertical pill: stacked dot-matrix HH / MM
    Rectangle {
        x: 0
        y: 0
        width: root.colW
        height: root.height
        radius: width / 2
        color: "#1B1B1D"

        Column {
            anchors.centerIn: parent
            spacing: 8

            DotMatrixText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.hhText
                dotColor: "#FFFFFF"
                dotSize: 2.3
                dotStep: 3.1
            }
            DotMatrixText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.mmText
                dotColor: "#FFFFFF"
                dotSize: 2.3
                dotStep: 3.1
            }
        }
    }

    // Top-right: Auto Rotate white rounded square
    Rectangle {
        x: root.colW + root.gap
        y: 0
        width: root.colW
        height: root.subH
        radius: 18
        color: displayService.autoRotate ? "#1B1B1D" : "#FFFFFF"
        border.width: displayService.autoRotate ? 0 : 1
        border.color: "#E2E5EB"

        Column {
            anchors.centerIn: parent
            spacing: 4

            GlyphIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: "rotate"
                iconColor: displayService.autoRotate ? "#FFFFFF" : "#151618"
                size: 20
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Auto Rotate"
                color: displayService.autoRotate ? "#FFFFFF" : "#4E525A"
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.weight: Font.Medium
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: !root.editMode && displayService.available
            cursorShape: Qt.PointingHandCursor
            onClicked: displayService.toggleAutoRotate()
        }
    }

    // Bottom-right: Don't Disturb red circle
    Rectangle {
        x: root.colW + root.gap
        y: root.subH + root.gap
        width: root.colW
        height: root.subH
        radius: Math.min(width, height) / 2
        color: configService.doNotDisturb ? "#D71921" : "#D71921"
        opacity: configService.doNotDisturb ? 1.0 : 0.88

        Column {
            anchors.centerIn: parent
            spacing: 3

            GlyphIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: "dnd"
                iconColor: "#FFFFFF"
                size: 19
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Don't Disturb"
                color: "#FFFFFF"
                font.family: Theme.fontFamily
                font.pixelSize: 8
                font.weight: Font.Medium
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: !root.editMode
            cursorShape: Qt.PointingHandCursor
            onClicked: configService.doNotDisturb = !configService.doNotDisturb
        }
    }
}

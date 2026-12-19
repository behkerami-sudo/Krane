import QtQuick
import KraneNext

Rectangle {
    id: root
    property string widgetId: "sysmon"
    property bool editMode: false
    signal movedTo(real px, real py)

    width: 248
    height: 122
    radius: Theme.radiusXl
    color: Theme.bgWidget
    border.width: editMode ? 2 : 1
    border.color: editMode ? Theme.primary : Theme.borderSubtle

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        Row {
            width: parent.width

            Text {
                text: "SYSTEM"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: Font.Bold
                font.letterSpacing: 1
                width: parent.width - 68
            }

            Text {
                text: sysStats.uptimeText
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: 10
                horizontalAlignment: Text.AlignRight
                width: 68
            }
        }

        // CPU meter
        Column {
            width: parent.width
            spacing: 4

            Row {
                width: parent.width
                Text { text: "CPU"; color: Theme.textSecondary; font.pixelSize: Theme.fontXs; width: 42 }
                Text {
                    text: Math.round(sysStats.cpuUsage * 100) + "%"
                        + (sysStats.temperatureC > 0 ? "  •  " + Math.round(sysStats.temperatureC) + "°C" : "")
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignRight
                    width: parent.width - 42
                }
            }

            Rectangle {
                width: parent.width
                height: 5
                radius: 3
                color: "#28FFFFFF"

                Rectangle {
                    width: Math.max(2, sysStats.cpuUsage * parent.width)
                    height: parent.height
                    radius: 3
                    color: Theme.primary
                    Behavior on width { NumberAnimation { duration: Theme.animationsEnabled ? 220 : 0 } }
                }
            }
        }

        // Memory meter
        Column {
            width: parent.width
            spacing: 4

            Row {
                width: parent.width
                Text { text: "RAM"; color: Theme.textSecondary; font.pixelSize: Theme.fontXs; width: 42 }
                Text {
                    text: sysStats.memoryUsedGiB.toFixed(1) + " / " + sysStats.memoryTotalGiB.toFixed(1) + " GiB"
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignRight
                    width: parent.width - 42
                }
            }

            Rectangle {
                width: parent.width
                height: 5
                radius: 3
                color: "#28FFFFFF"

                Rectangle {
                    width: Math.max(2, sysStats.memoryUsage * parent.width)
                    height: parent.height
                    radius: 3
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: Theme.animationsEnabled ? 220 : 0 } }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.editMode
        cursorShape: root.editMode ? Qt.SizeAllCursor : Qt.ArrowCursor
        drag.target: root
        onReleased: root.movedTo(root.x, root.y)
    }
}

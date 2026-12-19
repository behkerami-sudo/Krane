import QtQuick
import KraneNext

WidgetCard {
    id: root
    widgetId: "sysmon"

    Column {
        anchors.fill: parent
        spacing: 12

        // Consistent widget header row
        Row {
            width: parent.width

            Text {
                text: "SYSTEM"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Bold
                font.letterSpacing: 1
                width: parent.width - 84
            }

            Text {
                text: sysStats.uptimeText
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                horizontalAlignment: Text.AlignRight
                width: 84
            }
        }

        // CPU meter
        Column {
            width: parent.width
            spacing: 5

            Row {
                width: parent.width
                Text {
                    text: "CPU"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    width: 44
                }
                Text {
                    text: Math.round(sysStats.cpuUsage * 100) + "%"
                        + (sysStats.temperatureC > 0 ? "  •  " + Math.round(sysStats.temperatureC) + "°C" : "")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignRight
                    width: parent.width - 44
                }
            }

            Rectangle {
                width: parent.width
                height: 6
                radius: 3
                color: Theme.bgTrack

                Rectangle {
                    width: Math.max(3, sysStats.cpuUsage * parent.width)
                    height: parent.height
                    radius: 3
                    color: Theme.primary
                    Behavior on width { NumberAnimation { duration: Theme.motionActive ? 220 : 0 } }
                }
            }
        }

        // Memory meter
        Column {
            width: parent.width
            spacing: 5

            Row {
                width: parent.width
                Text {
                    text: "Memory"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    width: 58
                }
                Text {
                    text: sysStats.memoryUsedGiB.toFixed(1) + " / " + sysStats.memoryTotalGiB.toFixed(1) + " GiB"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignRight
                    width: parent.width - 58
                }
            }

            Rectangle {
                width: parent.width
                height: 6
                radius: 3
                color: Theme.bgTrack

                Rectangle {
                    width: Math.max(3, sysStats.memoryUsage * parent.width)
                    height: parent.height
                    radius: 3
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: Theme.motionActive ? 220 : 0 } }
                }
            }
        }
    }
}

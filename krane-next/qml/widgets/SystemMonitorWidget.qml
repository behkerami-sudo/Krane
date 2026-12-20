import QtQuick
import KraneNext

// Flat Material geometric System Info tile (small 1x1, medium 2x1, large 2x2).
WidgetCard {
    id: root
    widgetId: "sysmon"

    readonly property bool isSmall: sizePreset === "small" || width < 220
    readonly property bool isLarge: sizePreset === "large" || height >= 240

    Column {
        anchors.fill: parent
        spacing: root.isLarge ? 16 : 10

        // Header
        Row {
            width: parent.width

            Text {
                text: "SYSTEM"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Bold
                font.letterSpacing: 1.1
                width: root.isSmall ? parent.width : (parent.width - 80)
            }

            Text {
                visible: !root.isSmall
                text: sysStats.uptimeText
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                horizontalAlignment: Text.AlignRight
                width: 80
            }
        }

        // Compact numeric readout in small mode
        Column {
            visible: root.isSmall
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4
            topPadding: 6

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Math.round(sysStats.cpuUsage * 100) + "%"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 38
                font.weight: Font.Bold
                lineHeight: 0.95
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "CPU · " + Math.round(sysStats.memoryUsage * 100) + "% RAM"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Medium
            }
        }

        // CPU meter (medium & large)
        Column {
            visible: !root.isSmall
            width: parent.width
            spacing: 6

            Row {
                width: parent.width
                Text {
                    text: "CPU"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.Medium
                    width: 48
                }
                Text {
                    text: Math.round(sysStats.cpuUsage * 100) + "%"
                        + (sysStats.temperatureC > 0 ? "  ·  " + Math.round(sysStats.temperatureC) + "°C" : "")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.Bold
                    horizontalAlignment: Text.AlignRight
                    width: parent.width - 48
                }
            }

            Rectangle {
                width: parent.width
                height: root.isLarge ? 10 : 7
                radius: height / 2
                color: Theme.bgTrack

                Rectangle {
                    width: Math.max(4, sysStats.cpuUsage * parent.width)
                    height: parent.height
                    radius: height / 2
                    color: Theme.primary
                    Behavior on width { NumberAnimation { duration: Theme.motionActive ? 200 : 0 } }
                }
            }
        }

        // Memory meter (medium & large)
        Column {
            visible: !root.isSmall
            width: parent.width
            spacing: 6

            Row {
                width: parent.width
                Text {
                    text: "Memory"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.Medium
                    width: 58
                }
                Text {
                    text: sysStats.memoryUsedGiB.toFixed(1) + " / " + sysStats.memoryTotalGiB.toFixed(1) + " GiB"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.Bold
                    horizontalAlignment: Text.AlignRight
                    width: parent.width - 58
                }
            }

            Rectangle {
                width: parent.width
                height: root.isLarge ? 10 : 7
                radius: height / 2
                color: Theme.bgTrack

                Rectangle {
                    width: Math.max(4, sysStats.memoryUsage * parent.width)
                    height: parent.height
                    radius: height / 2
                    color: Theme.textPrimary
                    Behavior on width { NumberAnimation { duration: Theme.motionActive ? 200 : 0 } }
                }
            }
        }

        // Extra hardware stats on Large (2x2)
        Rectangle {
            visible: root.isLarge
            width: parent.width
            height: 1
            color: Theme.borderSubtle
        }

        Grid {
            visible: root.isLarge
            width: parent.width
            columns: 2
            rowSpacing: 10
            columnSpacing: 14

            Column {
                spacing: 2
                Text { text: "TEMPERATURE"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                Text { text: sysStats.temperatureC > 0 ? (Math.round(sysStats.temperatureC) + " °C") : "N/A"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.weight: Font.DemiBold }
            }
            Column {
                spacing: 2
                Text { text: "UPTIME"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                Text { text: sysStats.uptimeText; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.weight: Font.DemiBold }
            }
            Column {
                spacing: 2
                Text { text: "MEMORY %"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                Text { text: Math.round(sysStats.memoryUsage * 100) + "%"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.weight: Font.DemiBold }
            }
            Column {
                spacing: 2
                Text { text: "TARGET"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                Text { text: "MT8183 ARM64"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.DemiBold }
            }
        }
    }
}

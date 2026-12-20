import QtQuick
import KraneNext

// Flat Material geometric Battery tile (small 1x1, medium 2x1, large 2x2).
WidgetCard {
    id: root
    widgetId: "battery"

    readonly property bool isTall: sizePreset === "tall" || (width < 220 && height >= 240)
    readonly property bool isSmall: !isTall && (sizePreset === "small" || width < 220)
    readonly property bool isLarge: !isTall && (sizePreset === "large" || height >= 240)
    readonly property int pct: powerService.hasBattery ? powerService.batteryPercent : 100
    readonly property bool low: powerService.hasBattery && pct <= 20 && !powerService.charging
    readonly property color barColor: low ? Theme.danger : (powerService.charging ? Theme.primary : Theme.textPrimary)

    Column {
        anchors.fill: parent
        spacing: root.isLarge || root.isTall ? 14 : 8

        Row {
            width: parent.width

            Text {
                text: "BATTERY"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Bold
                font.letterSpacing: 1.1
                width: (root.isSmall || root.isTall) ? parent.width : (parent.width - 78)
            }

            Text {
                visible: !root.isSmall && !root.isTall
                text: !powerService.hasBattery
                    ? "AC POWER"
                    : (powerService.charging ? "CHARGING" : (powerService.onAcPower ? "PLUGGED" : "DISCHARGING"))
                color: powerService.charging ? Theme.primary : Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: Font.Bold
                horizontalAlignment: Text.AlignRight
                width: 78
            }
        }

        // Main charge percentage + status
        Column {
            width: parent.width
            spacing: 2

            Row {
                spacing: 8

                Text {
                    text: powerService.hasBattery ? (root.pct + "%") : "AC"
                    color: root.low ? Theme.danger : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: root.isSmall ? 38 : (root.isLarge ? 56 : (root.isTall ? 42 : 44))
                    font.weight: Font.Bold
                    lineHeight: 0.92
                    anchors.verticalCenter: parent.verticalCenter
                }

                AppIcon {
                    visible: !root.isSmall && !root.isTall
                    iconName: powerService.batteryIcon
                    size: root.isLarge ? 32 : 24
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Text {
                width: parent.width
                text: !powerService.hasBattery
                    ? "Desktop power"
                    : (powerService.timeText.length > 0 ? powerService.timeText : (powerService.charging ? "Charging" : "On battery"))
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                elide: Text.ElideRight
            }
        }

        // Vertical battery gauge on tall 1x2 tiles
        Rectangle {
            visible: root.isTall
            anchors.horizontalCenter: parent.horizontalCenter
            width: 58
            height: Math.max(88, root.height - 180)
            radius: 14
            color: Theme.bgTrack

            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: Math.max(12, Math.min(parent.height, (root.pct / 100.0) * parent.height))
                radius: 14
                color: root.barColor
                Behavior on height { NumberAnimation { duration: Theme.motionActive ? 220 : 0 } }
            }
        }

        // Flat horizontal pill gauge (small / medium / large)
        Rectangle {
            visible: !root.isTall
            width: parent.width
            height: root.isLarge ? 12 : 8
            radius: height / 2
            color: Theme.bgTrack

            Rectangle {
                width: Math.max(8, Math.min(parent.width, (root.pct / 100.0) * parent.width))
                height: parent.height
                radius: height / 2
                color: root.barColor
                Behavior on width { NumberAnimation { duration: Theme.motionActive ? 220 : 0 } }
            }
        }

        // Expanded details for Large (2x2) & Tall (1x2)
        Rectangle {
            visible: root.isLarge || root.isTall
            width: parent.width
            height: 1
            color: Theme.borderSubtle
        }

        Grid {
            visible: root.isLarge || root.isTall
            width: parent.width
            columns: root.isTall ? 1 : 2
            columnSpacing: 12
            rowSpacing: 8

            Column {
                spacing: 2
                Text { text: "POWER SOURCE"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                Text { text: powerService.onAcPower ? "AC Adapter" : "Battery"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.DemiBold }
            }
            Column {
                spacing: 2
                Text { text: "STATE"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                Text { text: root.low ? "Low Charge" : (powerService.charging ? "Charging" : "Normal"); color: root.low ? Theme.danger : Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.DemiBold }
            }
        }
    }
}

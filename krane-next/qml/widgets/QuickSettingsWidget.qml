import QtQuick
import KraneNext

// Flat Material geometric Quick Settings tile grid (small 1x1, medium 2x1, large 2x2).
WidgetCard {
    id: root
    widgetId: "quick"

    readonly property bool isSmall: sizePreset === "small" || width < 220
    readonly property bool isLarge: sizePreset === "large" || height >= 240

    readonly property var tileItems: [
        { id: "wifi", label: "Wi-Fi", icon: networkService.statusIcon, active: networkService.wifiEnabled, avail: networkService.available },
        { id: "bt", label: "Bluetooth", icon: "bluetooth-active", active: bluetoothService.powered, avail: bluetoothService.available },
        { id: "dnd", label: "DND", icon: "notifications-disabled", active: configService.doNotDisturb, avail: true },
        { id: "rotate", label: "Rotate", icon: "object-rotate-right", active: displayService.autoRotate, avail: displayService.available },
        { id: "kbd", label: "Keyboard", icon: "input-keyboard", active: keyboardService.visible, avail: keyboardService.available },
        { id: "settings", label: "Settings", icon: "preferences-system", active: shellState.settingsOpen, avail: true }
    ]

    function triggerAction(id) {
        if (id === "wifi") networkService.toggleWifi()
        else if (id === "bt") bluetoothService.togglePower()
        else if (id === "dnd") configService.doNotDisturb = !configService.doNotDisturb
        else if (id === "rotate") displayService.rotateNext()
        else if (id === "kbd") keyboardService.toggle()
        else if (id === "settings") shellState.openSettings("appearance")
    }

    Column {
        anchors.fill: parent
        spacing: 8

        Text {
            visible: !root.isSmall
            text: "QUICK SETTINGS"
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.Bold
            font.letterSpacing: 1.1
        }

        Grid {
            width: parent.width
            height: parent.height - (root.isSmall ? 0 : 24)
            columns: root.isSmall ? 2 : (root.isLarge ? 2 : 3)
            columnSpacing: 8
            rowSpacing: 8

            Repeater {
                model: root.isSmall ? root.tileItems.slice(0, 4) : root.tileItems
                delegate: Rectangle {
                    id: qTile
                    required property var modelData
                    readonly property int cols: root.isSmall ? 2 : (root.isLarge ? 2 : 3)
                    readonly property int rows: root.isSmall ? 2 : (root.isLarge ? 3 : 2)
                    width: Math.max(40, (parent.width - (cols - 1) * 8) / cols)
                    height: Math.max(38, (parent.height - (rows - 1) * 8) / rows)
                    radius: Theme.radiusMd
                    color: {
                        if (!modelData.avail) return Theme.bgTileDisabled
                        if (modelData.active) return Theme.tileContrastBg
                        return qMouse.containsMouse ? Theme.bgSurfaceHover : Theme.bgControl
                    }
                    scale: qMouse.pressed ? Theme.pressScale : 1.0

                    Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                    Behavior on scale { NumberAnimation { duration: Theme.animInstant } }

                    Row {
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            visible: qTile.modelData.active && !root.isSmall
                            width: 6; height: 6; radius: 3
                            color: Theme.primary
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        AppIcon {
                            iconName: qTile.modelData.icon
                            size: root.isSmall ? 18 : Theme.iconSm
                            opacity: qTile.modelData.avail ? 1.0 : 0.45
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            visible: !root.isSmall
                            text: qTile.modelData.label
                            color: qTile.modelData.active ? Theme.tileContrastText : Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: root.isLarge ? Theme.fontSm : Theme.fontXs
                            font.weight: Font.DemiBold
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: qMouse
                        anchors.fill: parent
                        enabled: !root.editMode && qTile.modelData.avail
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.triggerAction(qTile.modelData.id)
                    }
                }
            }
        }
    }
}

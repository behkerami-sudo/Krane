import QtQuick
import QtQuick.Window
import KraneNext

Window {
    id: cc
    width: 356
    height: contentCol.implicitHeight + 28
    visible: shellState.controlCenterOpen
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Popup
    title: "Krane Next Control Center"

    // Sub-views: "main" | "wifi" | "bluetooth"
    property string viewMode: "main"
    property string selectedSsid: ""
    property bool selectedSecured: false

    onVisibleChanged: {
        if (visible) {
            windowManager.configureOverlayWindow(cc, true, true)
            viewMode = "main"
            selectedSsid = ""
            audioService.refresh()
            brightnessService.refresh()
            networkService.refresh()
            bluetoothService.refresh()
        }
    }

    GlassCard {
        anchors.fill: parent

        Column {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 12

            // MAIN VIEW
            Column {
                visible: cc.viewMode === "main"
                width: parent.width
                spacing: 12

                // Header
                Row {
                    width: parent.width

                    Text {
                        text: "Control Center"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontLg
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Item { width: parent.width - 170; height: 1 }

                    ActionButton {
                        iconName: "preferences-system"
                        horizontalPadding: 8
                        onClicked: {
                            appIndex.launchCommand("lxqt-config")
                            shellState.closeAllPopups()
                        }
                    }
                }

                // 2x2 Quick Setting Tiles
                Grid {
                    width: parent.width
                    columns: 2
                    rowSpacing: 8
                    columnSpacing: 8

                    ToggleTile {
                        width: (parent.width - 8) / 2
                        title: "Wi-Fi"
                        subtitle: networkService.available
                            ? (networkService.wifiEnabled
                                ? (networkService.connected ? networkService.activeName : "Disconnected")
                                : "Off")
                            : "Unavailable"
                        iconName: networkService.statusIcon
                        active: networkService.wifiEnabled && networkService.available
                        available: networkService.available
                        expandable: true
                        onToggled: networkService.toggleWifi()
                        onExpandClicked: {
                            cc.viewMode = "wifi"
                            networkService.scanWifi()
                        }
                    }

                    ToggleTile {
                        width: (parent.width - 8) / 2
                        title: "Bluetooth"
                        subtitle: bluetoothService.available
                            ? (bluetoothService.powered
                                ? (bluetoothService.connectedDeviceName.length > 0 ? bluetoothService.connectedDeviceName : "On")
                                : "Off")
                            : "Unavailable"
                        iconName: bluetoothService.powered ? "bluetooth-active" : "bluetooth-disabled"
                        active: bluetoothService.powered && bluetoothService.available
                        available: bluetoothService.available
                        expandable: true
                        onToggled: bluetoothService.togglePower()
                        onExpandClicked: {
                            cc.viewMode = "bluetooth"
                            bluetoothService.refresh()
                        }
                    }

                    ToggleTile {
                        width: (parent.width - 8) / 2
                        title: "Do Not Disturb"
                        subtitle: configService.doNotDisturb ? "Popups muted" : "All alerts"
                        iconName: configService.doNotDisturb ? "notifications-disabled" : "preferences-desktop-notification-bell"
                        active: configService.doNotDisturb
                        onToggled: configService.doNotDisturb = !configService.doNotDisturb
                    }

                    ToggleTile {
                        width: (parent.width - 8) / 2
                        title: "Widgets"
                        subtitle: configService.showWidgets ? "Visible" : "Hidden"
                        iconName: "preferences-desktop"
                        active: configService.showWidgets
                        onToggled: configService.showWidgets = !configService.showWidgets
                    }
                }

                // Sliders Card
                Rectangle {
                    width: parent.width
                    implicitHeight: slidersCol.implicitHeight + 18
                    radius: Theme.radiusMd
                    color: "#16FFFFFF"
                    border.width: 1
                    border.color: Theme.borderSubtle

                    Column {
                        id: slidersCol
                        anchors.fill: parent
                        anchors.margins: 9
                        spacing: 4

                        StyledSlider {
                            width: parent.width
                            iconName: audioService.volumeIcon
                            from: 0
                            to: 150
                            value: audioService.volume
                            muted: audioService.muted
                            onIconClicked: audioService.toggleMute()
                            onUserMoved: (v) => audioService.setVolume(Math.round(v))
                        }

                        StyledSlider {
                            width: parent.width
                            iconName: audioService.micMuted ? "microphone-sensitivity-muted" : "audio-input-microphone"
                            from: 0
                            to: 100
                            value: audioService.micVolume
                            muted: audioService.micMuted
                            onIconClicked: audioService.toggleMicMute()
                            onUserMoved: (v) => audioService.setMicVolume(Math.round(v))
                        }

                        StyledSlider {
                            visible: brightnessService.available
                            width: parent.width
                            iconName: "display-brightness-symbolic"
                            from: 5
                            to: 100
                            value: brightnessService.brightness
                            onUserMoved: (v) => brightnessService.setBrightness(Math.round(v))
                        }
                    }
                }

                // MPRIS Media Card
                Rectangle {
                    visible: mprisService.hasPlayer
                    width: parent.width
                    height: 68
                    radius: Theme.radiusMd
                    color: "#16FFFFFF"
                    border.width: 1
                    border.color: Theme.borderSubtle

                    Row {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 10

                        Rectangle {
                            width: 46
                            height: 46
                            radius: Theme.radiusSm
                            color: "#26FFFFFF"
                            clip: true

                            Image {
                                visible: mprisService.artUrl.length > 0
                                anchors.fill: parent
                                source: mprisService.artUrl
                                fillMode: Image.PreserveAspectCrop
                            }

                            AppIcon {
                                visible: mprisService.artUrl.length === 0
                                anchors.centerIn: parent
                                iconName: "multimedia-player"
                                size: 24
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 156
                            spacing: 2

                            Text {
                                width: parent.width
                                text: mprisService.title.length > 0 ? mprisService.title : mprisService.playerName
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSm
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: mprisService.artist.length > 0 ? mprisService.artist : mprisService.playbackStatus
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                                elide: Text.ElideRight
                            }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            ActionButton {
                                glyph: "⏮"
                                iconSize: 16
                                horizontalPadding: 6
                                onClicked: mprisService.previous()
                            }
                            ActionButton {
                                glyph: mprisService.playing ? "⏸" : "▶"
                                iconSize: 16
                                horizontalPadding: 6
                                active: true
                                onClicked: mprisService.playPause()
                            }
                            ActionButton {
                                glyph: "⏭"
                                iconSize: 16
                                horizontalPadding: 6
                                onClicked: mprisService.next()
                            }
                        }
                    }
                }
            }

            // WI-FI SUB-VIEW
            Column {
                visible: cc.viewMode === "wifi"
                width: parent.width
                spacing: 10

                Row {
                    width: parent.width
                    spacing: 6

                    ActionButton {
                        glyph: "‹"
                        iconSize: 20
                        horizontalPadding: 8
                        onClicked: cc.viewMode = "main"
                    }

                    Text {
                        text: "Wi-Fi Networks"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontLg
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 110
                    }

                    ActionButton {
                        iconName: "view-refresh"
                        horizontalPadding: 8
                        onClicked: networkService.scanWifi()
                    }
                }

                Text {
                    visible: networkService.lastError.length > 0
                    width: parent.width
                    text: networkService.lastError
                    color: Theme.danger
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    wrapMode: Text.Wrap
                }

                ListView {
                    width: parent.width
                    height: 220
                    clip: true
                    spacing: 4
                    model: networkService.wifiNetworks

                    delegate: Rectangle {
                        required property var modelData
                        width: ListView.view.width
                        height: 44
                        radius: Theme.radiusSm
                        color: modelData.active
                            ? Theme.primarySoft
                            : (wifiRowMouse.containsMouse ? Theme.bgSurfaceHover : "#12FFFFFF")

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            AppIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                iconName: modelData.strength >= 60
                                    ? "network-wireless-signal-excellent"
                                    : (modelData.strength >= 30 ? "network-wireless-signal-good" : "network-wireless-signal-weak")
                                size: 18
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 80

                                Text {
                                    width: parent.width
                                    text: modelData.ssid || ""
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSm
                                    font.weight: modelData.active ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: (modelData.active ? "Connected • " : "") + (modelData.secured ? "Secured" : "Open")
                                    color: modelData.active ? Theme.accent : Theme.textMuted
                                    font.pixelSize: 10
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: (modelData.strength || 0) + "%"
                                color: Theme.textSecondary
                                font.pixelSize: Theme.fontXs
                            }
                        }

                        MouseArea {
                            id: wifiRowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.active) return
                                if (modelData.secured) {
                                    cc.selectedSsid = modelData.ssid
                                    cc.selectedSecured = true
                                    wifiPass.forceActiveFocus()
                                } else {
                                    networkService.connectWifi(modelData.ssid)
                                }
                            }
                        }
                    }
                }

                // Inline Wi-Fi password bar
                Row {
                    visible: cc.selectedSsid.length > 0 && cc.selectedSecured
                    width: parent.width
                    spacing: 6

                    Rectangle {
                        width: parent.width - 86
                        height: 34
                        radius: Theme.radiusSm
                        color: "#22FFFFFF"
                        border.width: 1
                        border.color: Theme.primary

                        TextInput {
                            id: wifiPass
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSm

                            Text {
                                visible: parent.text.length === 0
                                text: "Password for " + cc.selectedSsid
                                color: Theme.textMuted
                                font: parent.font
                            }

                            Keys.onReturnPressed: {
                                networkService.connectWifi(cc.selectedSsid, text)
                                text = ""
                                cc.selectedSsid = ""
                            }
                        }
                    }

                    ActionButton {
                        text: "Join"
                        active: true
                        onClicked: {
                            networkService.connectWifi(cc.selectedSsid, wifiPass.text)
                            wifiPass.text = ""
                            cc.selectedSsid = ""
                        }
                    }
                }
            }

            // BLUETOOTH SUB-VIEW
            Column {
                visible: cc.viewMode === "bluetooth"
                width: parent.width
                spacing: 10

                Row {
                    width: parent.width
                    spacing: 6

                    ActionButton {
                        glyph: "‹"
                        iconSize: 20
                        horizontalPadding: 8
                        onClicked: cc.viewMode = "main"
                    }

                    Text {
                        text: "Bluetooth Devices"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontLg
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 120
                    }

                    ActionButton {
                        text: bluetoothService.discovering ? "Stop" : "Scan"
                        active: bluetoothService.discovering
                        onClicked: bluetoothService.setDiscovering(!bluetoothService.discovering)
                    }
                }

                ListView {
                    width: parent.width
                    height: 220
                    clip: true
                    spacing: 4
                    model: bluetoothService.devices

                    delegate: Rectangle {
                        required property var modelData
                        width: ListView.view.width
                        height: 44
                        radius: Theme.radiusSm
                        color: modelData.connected
                            ? Theme.primarySoft
                            : (btRowMouse.containsMouse ? Theme.bgSurfaceHover : "#12FFFFFF")

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            AppIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                iconName: modelData.icon || "bluetooth"
                                size: 18
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 108

                                Text {
                                    width: parent.width
                                    text: modelData.name || "Device"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSm
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: modelData.connected ? "Connected" : (modelData.paired ? "Paired" : "Available")
                                    color: modelData.connected ? Theme.accent : Theme.textMuted
                                    font.pixelSize: 10
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.connected ? "Disconnect" : "Connect"
                                color: Theme.primary
                                font.pixelSize: Theme.fontXs
                                font.weight: Font.DemiBold
                            }
                        }

                        MouseArea {
                            id: btRowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bluetoothService.toggleDeviceConnection(modelData.path)
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window
import KraneNext

Window {
    id: cc
    property int maxAllowedHeight: 680
    width: 420
    height: Math.min(maxAllowedHeight, contentCol.implicitHeight + Theme.spaceLg * 2)
    property bool isOpen: shellState.controlCenterOpen
    property bool closing: false
    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    title: "Krane Next Control Center"

    // Sub-views: "main" | "wifi" | "bluetooth"
    property string viewMode: "main"
    property string selectedSsid: ""
    property bool selectedSecured: false
    property bool showWifiPass: false

    onActiveChanged: {
        if (!active && visible && !closing) {
            shellState.closeAllPopups()
        }
    }

    onIsOpenChanged: {
        if (isOpen) {
            closeTimer.stop()
            closing = false
            visible = true
            windowManager.configureOverlayWindow(cc, true, true, "popup")
            viewMode = "main"
            selectedSsid = ""
            showWifiPass = false
            networkService.clearError()
            bluetoothService.clearError()
            audioService.refresh()
            brightnessService.refresh()
            networkService.refresh()
            bluetoothService.refresh()
            displayService.refresh()
            keyboardService.detectBackend()
            requestActivate()
            ccCard.opacity = 1.0
            ccCard.scale = 1.0
        } else if (visible) {
            if (!Theme.motionActive) {
                visible = false
                return
            }
            closing = true
            ccCard.opacity = 0.0
            ccCard.scale = Theme.popupStartScale
            closeTimer.interval = Theme.animFast + 10
            closeTimer.restart()
        }
    }

    Timer {
        id: closeTimer
        repeat: false
        onTriggered: {
            cc.closing = false
            cc.visible = false
        }
    }

    GlassCard {
        id: ccCard
        anchors.fill: parent
        clip: true
        opacity: 0.0
        scale: Theme.popupStartScale
        transformOrigin: Item.BottomRight

        Behavior on opacity {
            NumberAnimation { duration: cc.closing ? Theme.animFast : Theme.animNormal; easing.type: Theme.easeOut }
        }
        Behavior on scale {
            NumberAnimation {
                duration: cc.closing ? Theme.animFast : Theme.animNormal
                easing.type: cc.closing ? Theme.easeIn : Theme.easeSpring
                easing.overshoot: Theme.springOvershoot * 0.55
            }
        }

        Flickable {
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            contentHeight: contentCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Column {
                id: contentCol
                width: parent.width
                spacing: Theme.spaceMd

                // MAIN VIEW
                Column {
                    visible: cc.viewMode === "main"
                    width: parent.width
                    spacing: Theme.spaceMd

                    // Header
                    Row {
                        width: parent.width
                        spacing: 6

                        Column {
                            width: parent.width - 108
                            anchors.verticalCenter: parent.verticalCenter

                            Text {
                                text: "Control Center"
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontLg
                                font.weight: Font.DemiBold
                            }

                            Text {
                                visible: powerService.hasBattery && powerService.timeText.length > 0
                                text: powerService.batteryPercent + "% • " + powerService.timeText
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                            }
                        }

                        ActionButton {
                            iconName: "system-lock-screen"
                            horizontalPadding: 8
                            onClicked: {
                                shellState.closeAllPopups()
                                powerService.lockScreen()
                            }
                        }

                        ActionButton {
                            iconName: "preferences-system"
                            horizontalPadding: 8
                            onClicked: shellState.openSettings("appearance")
                        }
                    }

                    // 2x3 Quick Setting Tiles (Wi-Fi, Bluetooth, Rotate, Keyboard, DND, Widgets)
                    Grid {
                        width: parent.width
                        columns: 2
                        rowSpacing: Theme.spaceSm
                        columnSpacing: Theme.spaceSm

                        ToggleTile {
                            width: (parent.width - Theme.spaceSm) / 2
                            title: "Wi-Fi"
                            subtitle: networkService.available
                                ? (networkService.wifiEnabled
                                    ? (networkService.connecting ? "Connecting…" : (networkService.connected ? networkService.activeName : "Disconnected"))
                                    : "Off")
                                : "Unavailable"
                            iconName: networkService.statusIcon
                            active: networkService.wifiEnabled && networkService.available
                            available: networkService.available
                            expandable: true
                            onToggled: networkService.toggleWifi()
                            onExpandClicked: {
                                cc.viewMode = "wifi"
                                networkService.clearError()
                                networkService.scanWifi()
                            }
                        }

                        ToggleTile {
                            width: (parent.width - Theme.spaceSm) / 2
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
                                bluetoothService.clearError()
                                bluetoothService.refresh()
                            }
                        }

                        ToggleTile {
                            width: (parent.width - Theme.spaceSm) / 2
                            title: "Rotate"
                            subtitle: displayService.available
                                ? (displayService.autoRotate ? "Auto • " + displayService.rotation : displayService.rotation)
                                : "No xrandr"
                            iconName: displayService.autoRotate ? "rotation-allowed" : "object-rotate-right"
                            active: displayService.autoRotate || displayService.rotation !== "normal"
                            available: displayService.available
                            expandable: displayService.sensorAvailable
                            onToggled: displayService.rotateNext()
                            onExpandClicked: {
                                displayService.toggleAutoRotate()
                                configService.autoRotate = displayService.autoRotate
                            }
                        }

                        ToggleTile {
                            width: (parent.width - Theme.spaceSm) / 2
                            title: "Keyboard"
                            subtitle: keyboardService.available ? keyboardService.backendName : "Install onboard"
                            iconName: "input-keyboard"
                            active: keyboardService.visible
                            available: keyboardService.available
                            onToggled: keyboardService.toggle()
                        }

                        ToggleTile {
                            width: (parent.width - Theme.spaceSm) / 2
                            title: "Do Not Disturb"
                            subtitle: configService.doNotDisturb ? "Popups muted" : "All alerts"
                            iconName: configService.doNotDisturb ? "notifications-disabled" : "preferences-desktop-notification-bell"
                            active: configService.doNotDisturb
                            onToggled: configService.doNotDisturb = !configService.doNotDisturb
                        }

                        ToggleTile {
                            width: (parent.width - Theme.spaceSm) / 2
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
                        implicitHeight: slidersCol.implicitHeight + Theme.spaceMd * 2
                        radius: Theme.radiusLg
                        color: Theme.bgCard
                        border.width: 1
                        border.color: Theme.borderSubtle

                        Column {
                            id: slidersCol
                            anchors.fill: parent
                            anchors.margins: Theme.spaceMd
                            spacing: 6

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
                                from: 2
                                to: 100
                                value: brightnessService.brightness
                                onUserMoved: (v) => brightnessService.setBrightness(Math.round(v))
                            }

                            Text {
                                visible: audioService.lastError.length > 0
                                width: parent.width
                                text: audioService.lastError
                                color: Theme.danger
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                                wrapMode: Text.Wrap
                            }

                            Text {
                                visible: brightnessService.lastError.length > 0
                                width: parent.width
                                text: brightnessService.lastError
                                color: Theme.danger
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                                wrapMode: Text.Wrap
                            }
                        }
                    }

                    // MPRIS Media Card
                    Rectangle {
                        visible: mprisService.hasPlayer
                        width: parent.width
                        height: 78
                        radius: Theme.radiusLg
                        color: Theme.bgCard
                        border.width: 1
                        border.color: Theme.borderSubtle

                        Row {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 12

                            Rectangle {
                                width: 54
                                height: 54
                                radius: Theme.radiusSm
                                color: Theme.bgControl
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
                                    size: Theme.iconLg
                                }
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(80, parent.width - 196)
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
                                spacing: 4

                                ActionButton {
                                    glyph: "⏮"
                                    iconSize: 18
                                    horizontalPadding: 7
                                    onClicked: mprisService.previous()
                                }
                                ActionButton {
                                    glyph: mprisService.playing ? "⏸" : "▶"
                                    iconSize: 18
                                    horizontalPadding: 7
                                    active: true
                                    onClicked: mprisService.playPause()
                                }
                                ActionButton {
                                    glyph: "⏭"
                                    iconSize: 18
                                    horizontalPadding: 7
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
                            text: networkService.scanning ? "Scanning Wi-Fi…" : "Wi-Fi Networks"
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
                            height: Theme.rowHeight
                            radius: Theme.radiusMd
                            color: modelData.active
                                ? Theme.primarySoft
                                : (wifiRowMouse.containsMouse ? Theme.bgSurfaceHover : Theme.bgCard)

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 10
                                spacing: 10

                                AppIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    iconName: modelData.strength >= 60
                                        ? "network-wireless-signal-excellent"
                                        : (modelData.strength >= 30 ? "network-wireless-signal-good" : "network-wireless-signal-weak")
                                    size: Theme.iconMd
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - (modelData.active ? 168 : 88)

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
                                        font.pixelSize: Theme.fontXs
                                    }
                                }

                                ActionButton {
                                    visible: !!modelData.active
                                    text: "Disconnect"
                                    danger: true
                                    implicitHeight: Theme.touchMode ? 36 : 30
                                    horizontalPadding: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    onClicked: networkService.disconnectWifi()
                                }

                                Text {
                                    visible: !modelData.active
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: (modelData.strength || 0) + "%"
                                    color: Theme.textSecondary
                                    font.pixelSize: Theme.fontXs
                                }
                            }

                            MouseArea {
                                id: wifiRowMouse
                                anchors.fill: parent
                                visible: !modelData.active
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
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
                            width: parent.width - 134
                            height: Theme.controlHeight
                            radius: Theme.radiusSm
                            color: Theme.bgCardStrong
                            border.width: 1
                            border.color: Theme.primary

                            TextInput {
                                id: wifiPass
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: cc.showWifiPass ? TextInput.Normal : TextInput.Password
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
                            text: cc.showWifiPass ? "Hide" : "Show"
                            horizontalPadding: 6
                            onClicked: cc.showWifiPass = !cc.showWifiPass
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
                            text: bluetoothService.discovering ? "Scanning…" : "Bluetooth Devices"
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

                    Text {
                        visible: bluetoothService.lastError.length > 0
                        width: parent.width
                        text: bluetoothService.lastError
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
                        model: bluetoothService.devices

                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: Theme.rowHeight
                            radius: Theme.radiusMd
                            color: modelData.connected
                                ? Theme.primarySoft
                                : (btRowMouse.containsMouse ? Theme.bgSurfaceHover : Theme.bgCard)

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 10

                                AppIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    iconName: modelData.icon || "bluetooth"
                                    size: Theme.iconMd
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 128

                                    Text {
                                        width: parent.width
                                        text: modelData.name || "Device"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSm
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: modelData.connected ? "Connected" : (modelData.paired ? "Paired" : "Tap to pair")
                                        color: modelData.connected ? Theme.accent : Theme.textMuted
                                        font.pixelSize: Theme.fontXs
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.connected ? "Disconnect" : (modelData.paired ? "Connect" : "Pair")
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
}

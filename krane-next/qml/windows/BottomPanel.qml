import QtQuick
import QtQuick.Window
import KraneNext

Window {
    id: panel
    visible: true
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
    title: "Krane Next Panel"

    property string clockTime: ""
    property string clockDate: ""

    function updateClock() {
        const now = new Date()
        panel.clockTime = Qt.formatTime(now, configService.use24HourClock ? "HH:mm" : "h:mm AP")
        panel.clockDate = Qt.formatDate(now, "ddd MMM d")
        const msToNextMinute = Math.max(1000, (60 - now.getSeconds()) * 1000 - now.getMilliseconds() + 50)
        clockTimer.interval = msToNextMinute
        clockTimer.restart()
    }

    Component.onCompleted: {
        windowManager.configureDockWindow(panel, height)
        updateClock()
    }

    onHeightChanged: windowManager.updateDockStrut(panel, height)
    onWidthChanged: windowManager.updateDockStrut(panel, height)

    Connections {
        target: configService
        function onUse24HourClockChanged() { panel.updateClock() }
    }

    Connections {
        target: trayService
        function onMenuReady(serviceId, menuItems, gx, gy) {
            trayMenuWin.serviceId = serviceId
            trayMenuWin.items = menuItems
            trayMenuWin.x = Math.max(8, Math.min(gx - Math.round(trayMenuWin.width / 2), panel.x + panel.width - trayMenuWin.width - 8))
            trayMenuWin.y = panel.y - trayMenuWin.height - 6
            trayMenuWin.visible = true
            trayMenuWin.requestActivate()
        }
    }

    Timer {
        id: clockTimer
        interval: 60000
        repeat: false
        running: false
        onTriggered: panel.updateClock()
    }

    // Floating DBusMenu popup window for StatusNotifierItem tray icons
    Window {
        id: trayMenuWin
        property string serviceId: ""
        property var items: []
        width: 236
        height: trayMenuCard.implicitHeight
        visible: false
        color: "transparent"
        flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
        title: "Krane Tray Menu"

        onActiveChanged: {
            if (!active && visible) visible = false
        }
        onVisibleChanged: {
            if (visible) {
                windowManager.configureOverlayWindow(trayMenuWin, true, true, "popup")
            }
        }

        ContextMenu {
            id: trayMenuCard
            open: true
            width: trayMenuWin.width
            items: trayMenuWin.items
            onItemTriggered: (actionId) => {
                trayMenuWin.visible = false
                const idNum = parseInt(actionId, 10)
                if (!isNaN(idNum)) {
                    trayService.triggerMenuItem(trayMenuWin.serviceId, idNum)
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: windowManager.compositorActive ? Theme.bgPanel : Theme.bgPanelOpaque

        // Subtle Remix top hairline divider
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: Theme.borderSubtle
        }

        // Touch swipe-up gesture on taskbar opens Start Drawer
        DragHandler {
            id: swipeUpHandler
            target: null
            xAxis.enabled: false
            yAxis.enabled: true
            onActiveChanged: {
                if (!active && translation.y < -28) {
                    shellState.togglePopup("launcher")
                }
            }
        }

        // Left fixed controls: Start button + Palette + Pinned apps
        Row {
            id: leftFixed
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 6
            spacing: 4

            // Start button (Remix 4-dot geometric emblem)
            Rectangle {
                id: startBtn
                width: Theme.touchMode ? 44 : 40
                height: Theme.touchMode ? 42 : 38
                radius: Theme.radiusMd
                anchors.verticalCenter: parent.verticalCenter
                color: {
                    if (shellState.launcherOpen) return Theme.primarySoft
                    if (startMouse.containsMouse) return Theme.bgSurfaceHover
                    return "transparent"
                }
                border.width: shellState.launcherOpen ? 1 : 0
                border.color: Theme.primary

                Behavior on color { ColorAnimation { duration: Theme.animFast } }

                Grid {
                    anchors.centerIn: parent
                    columns: 2
                    spacing: 3

                    Repeater {
                        model: 4
                        Rectangle {
                            required property int index
                            width: 6
                            height: 6
                            radius: 2
                            color: index === 0 ? Theme.accent : Theme.primary
                        }
                    }
                }

                MouseArea {
                    id: startMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shellState.togglePopup("launcher")
                }
            }

            // Quick Command Palette trigger
            Rectangle {
                width: Theme.touchMode ? 40 : 34
                height: Theme.touchMode ? 40 : 34
                radius: Theme.radiusSm
                anchors.verticalCenter: parent.verticalCenter
                color: shellState.paletteOpen
                    ? Theme.primarySoft
                    : (palMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")

                Text {
                    anchors.centerIn: parent
                    text: "⌕"
                    color: shellState.paletteOpen ? Theme.primary : Theme.textSecondary
                    font.pixelSize: 18
                }

                MouseArea {
                    id: palMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shellState.togglePopup("palette")
                }
            }

            Rectangle {
                width: 1
                height: 22
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.borderSubtle
            }

            // Pinned app shortcuts
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Repeater {
                    model: appIndex.pinnedAppEntries(configService.pinnedApps)
                    delegate: Rectangle {
                        required property var modelData
                        width: Theme.touchMode ? 40 : 36
                        height: Theme.touchMode ? 40 : 36
                        radius: Theme.radiusSm
                        color: pinMouse.containsMouse ? Theme.bgSurfaceHover : "transparent"

                        AppIcon {
                            anchors.centerIn: parent
                            iconName: modelData.icon || "application-x-executable"
                            size: 22
                        }

                        MouseArea {
                            id: pinMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: appIndex.launchApp(modelData.desktopId)
                        }
                    }
                }
            }

            Rectangle {
                visible: windowManager.windows.length > 0
                width: 1
                height: 22
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.borderSubtle
            }
        }

        // Scrollable running Openbox window list bounded cleanly between leftFixed and rightRow
        ListView {
            id: windowStrip
            orientation: ListView.Horizontal
            anchors.left: leftFixed.right
            anchors.leftMargin: 6
            anchors.right: rightRow.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: 38
            spacing: 4
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: windowManager.windows

            delegate: Rectangle {
                required property var modelData
                readonly property bool isActive: !!modelData.active
                readonly property bool isMinimized: !!modelData.minimized
                readonly property bool isUrgent: !!modelData.urgent

                height: windowStrip.height
                width: configService.showWindowLabels ? Math.min(168, Math.max(96, Math.floor(windowStrip.width / Math.max(1, windowStrip.count)) - 4)) : 40
                radius: Theme.radiusSm
                color: {
                    if (isUrgent) return "#44FFB74D"
                    if (isActive) return "#26FFFFFF"
                    if (winMouse.containsMouse) return Theme.bgSurfaceHover
                    return "#12FFFFFF"
                }

                Behavior on color { ColorAnimation { duration: Theme.animFast } }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    AppIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        iconName: modelData.iconName || "application-x-executable"
                        size: 20
                        opacity: isMinimized ? 0.55 : 1.0
                    }

                    Text {
                        visible: configService.showWindowLabels && parent.width >= 80
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 28
                        text: modelData.title || modelData.wmClass || "Window"
                        color: isActive ? Theme.textPrimary : (isMinimized ? Theme.textMuted : Theme.textSecondary)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                        font.weight: isActive ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: isActive ? 22 : (isMinimized ? 6 : 12)
                    height: 2.5
                    radius: 2
                    color: isUrgent ? Theme.warning : (isActive ? Theme.primary : Theme.textMuted)

                    Behavior on width { NumberAnimation { duration: Theme.animFast } }
                }

                MouseArea {
                    id: winMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.MiddleButton) {
                            windowManager.closeWindow(modelData.windowId)
                        } else {
                            shellState.closeAllPopups()
                            windowManager.activateOrMinimize(modelData.windowId)
                        }
                    }
                }
            }
        }

        // Right cluster: Workspaces + Tray + OSK + Status Cluster + Clock + Notification Bell
        Row {
            id: rightRow
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 6
            spacing: 5

            // Workspace switcher
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Repeater {
                    model: windowManager.workspaces
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isCurrent: !!modelData.active
                        readonly property bool occupied: (modelData.windowCount || 0) > 0

                        width: isCurrent ? 30 : (Theme.touchMode ? 28 : 22)
                        height: Theme.touchMode ? 28 : 22
                        radius: 6
                        color: isCurrent
                            ? Theme.primary
                            : (wsMouse.containsMouse ? Theme.bgSurfaceHover : (occupied ? "#22FFFFFF" : "#10FFFFFF"))

                        Behavior on width { NumberAnimation { duration: Theme.animFast } }
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }

                        Text {
                            anchors.centerIn: parent
                            text: String((modelData.index || 0) + 1)
                            color: isCurrent ? "#FFFFFF" : (occupied ? Theme.textPrimary : Theme.textMuted)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                            font.weight: isCurrent ? Font.DemiBold : Font.Normal
                        }

                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: windowManager.switchWorkspace(modelData.index)
                            onWheel: (wheel) => {
                                windowManager.cycleWorkspace(wheel.angleDelta.y > 0 ? -1 : 1)
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: 1
                height: 22
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.borderSubtle
            }

            // StatusNotifierItem System Tray
            Row {
                visible: trayService.items.length > 0
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Repeater {
                    model: trayService.items
                    delegate: Rectangle {
                        required property var modelData
                        width: Theme.touchMode ? 34 : 28
                        height: Theme.touchMode ? 36 : 30
                        radius: Theme.radiusSm
                        color: trayMouse.containsMouse ? Theme.bgSurfaceHover : "transparent"

                        AppIcon {
                            anchors.centerIn: parent
                            iconName: modelData.iconName || "application-x-executable"
                            size: 16
                        }

                        MouseArea {
                            id: trayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (mouse) => {
                                const pt = mapToGlobal(mouse.x, mouse.y)
                                const gx = Math.round(pt.x)
                                const gy = Math.round(pt.y)
                                if (mouse.button === Qt.RightButton) {
                                    trayService.contextMenuItem(modelData.id, gx, gy)
                                } else if (mouse.button === Qt.MiddleButton) {
                                    trayService.secondaryActivateItem(modelData.id, gx, gy)
                                } else {
                                    trayService.activateItem(modelData.id, gx, gy)
                                }
                            }
                        }
                    }
                }
            }

            // On-Screen Keyboard toggle button (essential on Lenovo Chromebook Duet)
            Rectangle {
                visible: keyboardService.available
                width: Theme.touchMode ? 38 : 32
                height: Theme.touchMode ? 38 : 32
                radius: Theme.radiusSm
                anchors.verticalCenter: parent.verticalCenter
                color: keyboardService.visible
                    ? Theme.primarySoft
                    : (kbdMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")

                AppIcon {
                    anchors.centerIn: parent
                    iconName: "input-keyboard"
                    size: 16
                }

                MouseArea {
                    id: kbdMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: keyboardService.toggle()
                }
            }

            // Quick Status Cluster -> toggles Control Center
            Rectangle {
                id: statusCluster
                height: Theme.touchMode ? 38 : 34
                width: statusRow.implicitWidth + 16
                radius: Theme.radiusSm
                anchors.verticalCenter: parent.verticalCenter
                color: shellState.controlCenterOpen
                    ? Theme.primarySoft
                    : (statusMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")
                border.width: shellState.controlCenterOpen ? 1 : 0
                border.color: Theme.primary

                Row {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 8

                    AppIcon {
                        iconName: networkService.statusIcon
                        size: 16
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    AppIcon {
                        visible: bluetoothService.available && bluetoothService.powered
                        iconName: "bluetooth-active"
                        size: 15
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    AppIcon {
                        iconName: audioService.volumeIcon
                        size: 16
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Row {
                        visible: powerService.hasBattery
                        spacing: 3
                        anchors.verticalCenter: parent.verticalCenter

                        AppIcon {
                            iconName: powerService.batteryIcon
                            size: 16
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: powerService.batteryPercent + "%"
                            color: powerService.batteryPercent <= 15 && !powerService.charging
                                ? Theme.danger
                                : Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                MouseArea {
                    id: statusMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shellState.togglePopup("control")
                }
            }

            // Clock
            Rectangle {
                height: Theme.touchMode ? 40 : 36
                width: clockCol.implicitWidth + 14
                radius: Theme.radiusSm
                anchors.verticalCenter: parent.verticalCenter
                color: clockMouse.containsMouse ? Theme.bgSurfaceHover : "transparent"

                Column {
                    id: clockCol
                    anchors.centerIn: parent
                    spacing: -1

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: panel.clockTime
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                        font.weight: Font.DemiBold
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: panel.clockDate
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                MouseArea {
                    id: clockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shellState.togglePopup("notifications")
                }
            }

            // Notification Bell + unread badge
            Rectangle {
                width: Theme.touchMode ? 40 : 34
                height: Theme.touchMode ? 40 : 34
                radius: Theme.radiusSm
                anchors.verticalCenter: parent.verticalCenter
                color: shellState.notificationsOpen
                    ? Theme.primarySoft
                    : (bellMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")
                border.width: shellState.notificationsOpen ? 1 : 0
                border.color: Theme.primary

                AppIcon {
                    anchors.centerIn: parent
                    iconName: notificationService.doNotDisturb
                        ? "notifications-disabled"
                        : "preferences-desktop-notification-bell"
                    size: 16
                    opacity: notificationService.doNotDisturb ? 0.65 : 1.0
                }

                Rectangle {
                    visible: notificationService.unreadCount > 0 && !notificationService.doNotDisturb
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 4
                    anchors.rightMargin: 4
                    width: Math.max(14, badgeTxt.implicitWidth + 5)
                    height: 14
                    radius: 7
                    color: Theme.primary

                    Text {
                        id: badgeTxt
                        anchors.centerIn: parent
                        text: notificationService.unreadCount > 9 ? "9+" : String(notificationService.unreadCount)
                        color: "#FFFFFF"
                        font.pixelSize: 9
                        font.weight: Font.Bold
                    }
                }

                MouseArea {
                    id: bellMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shellState.togglePopup("notifications")
                }
            }
        }
    }
}

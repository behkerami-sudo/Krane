import QtQuick
import QtQuick.Window
import KraneNext

Window {
    id: panel
    property int strutHeight: 64
    property bool dockShown: true
    signal pointerLeftDock()

    visible: true
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
    title: "Krane Next Panel"

    property string clockTime: ""
    property string clockDate: ""
    property bool dockWindowVisible: true

    readonly property bool isFloating: configService.panelFloating
    readonly property int effectiveRadius: isFloating ? configService.panelCornerRadius : 0
    readonly property bool centerIcons: configService.panelIconAlignment === "center"

    function updateClock() {
        const now = new Date()
        panel.clockTime = Qt.formatTime(now, configService.use24HourClock ? "HH:mm" : "h:mm AP")
        panel.clockDate = Qt.formatDate(now, "ddd MMM d")
        const msToNextMinute = Math.max(1000, (60 - now.getSeconds()) * 1000 - now.getMilliseconds() + 50)
        clockTimer.interval = msToNextMinute
        clockTimer.restart()
    }

    function syncDockVisibility() {
        if (dockShown) {
            hideCommitTimer.stop()
            if (!visible) visible = true
            panelBody.opacity = 1.0
            dockSlide.y = 0
        } else {
            if (!Theme.motionActive) {
                panelBody.opacity = 0.0
                dockSlide.y = height + (isFloating ? configService.panelBottomMargin : 0) + 12
                visible = false
                return
            }
            panelBody.opacity = 0.0
            dockSlide.y = height + (isFloating ? configService.panelBottomMargin : 0) + 12
            hideCommitTimer.interval = Theme.animDock + 15
            hideCommitTimer.restart()
        }
    }

    Component.onCompleted: {
        windowManager.configureDockWindow(panel, strutHeight)
        updateClock()
        syncDockVisibility()
    }

    onDockShownChanged: syncDockVisibility()
    onStrutHeightChanged: windowManager.updateDockStrut(panel, strutHeight)
    onWidthChanged: windowManager.updateDockStrut(panel, strutHeight)
    onHeightChanged: windowManager.updateDockStrut(panel, strutHeight)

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

    // Single-shot timer hides the X11 window only after the GPU slide-out animation completes
    Timer {
        id: hideCommitTimer
        repeat: false
        onTriggered: {
            if (!panel.dockShown) {
                panel.visible = false
            }
        }
    }

    // Single-shot leave debounce (stopped when hovered or hidden — zero continuous polling)
    Timer {
        id: autoHideLeaveTimer
        interval: 850
        repeat: false
        onTriggered: {
            if (!dockHover.hovered && !shellState.anyPopupOpen) {
                panel.pointerLeftDock()
            }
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
        width: 268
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
        id: panelBody
        anchors.fill: parent
        radius: panel.effectiveRadius
        color: windowManager.compositorActive ? Theme.bgPanel : Theme.bgPanelOpaque
        border.width: panel.isFloating ? 1 : 0
        border.color: Theme.borderStrong
        clip: true
        opacity: 1.0

        transform: Translate {
            id: dockSlide
            y: 0
            Behavior on y {
                NumberAnimation {
                    duration: Theme.animDock
                    easing.type: panel.dockShown ? Theme.easeSpring : Theme.easeIn
                    easing.overshoot: panel.dockShown ? Theme.springOvershoot * 0.45 : 0.0
                }
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animDock
                easing.type: Theme.easeOut
            }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.animFast; easing.type: Theme.easeOut }
        }

        HoverHandler {
            id: dockHover
            onHoveredChanged: {
                if (hovered) {
                    autoHideLeaveTimer.stop()
                } else if (configService.panelVisibility === "auto" || configService.panelVisibility === "intelligent") {
                    autoHideLeaveTimer.restart()
                }
            }
        }

        // Subtle top hairline divider for full-width mode
        Rectangle {
            visible: !panel.isFloating
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: Theme.borderSubtle
        }

        // Touch swipe-up gesture on dock opens Start Drawer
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

        // Left fixed controls: Start button + Palette
        Row {
            id: leftControls
            anchors.left: parent.left
            anchors.leftMargin: panel.isFloating ? 12 : 10
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 8
            spacing: 6

            // Start button (Remix 4-dot geometric emblem)
            Rectangle {
                id: startBtn
                width: Theme.touchTarget
                height: Math.min(parent.height, Theme.touchTarget)
                radius: Theme.radiusMd
                anchors.verticalCenter: parent.verticalCenter
                color: {
                    if (shellState.launcherOpen) return Theme.primarySoft
                    if (startMouse.containsMouse) return Theme.bgSurfaceHover
                    return "transparent"
                }
                border.width: shellState.launcherOpen ? 1 : 0
                border.color: Theme.primary
                scale: startMouse.pressed ? Theme.pressScale : 1.0

                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut } }

                Grid {
                    anchors.centerIn: parent
                    columns: 2
                    spacing: 3

                    Repeater {
                        model: 4
                        Rectangle {
                            required property int index
                            width: 7
                            height: 7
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
                width: Theme.controlHeight
                height: Math.min(parent.height, Theme.controlHeight)
                radius: Theme.radiusMd
                anchors.verticalCenter: parent.verticalCenter
                color: shellState.paletteOpen
                    ? Theme.primarySoft
                    : (palMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")
                scale: palMouse.pressed ? Theme.pressScale : 1.0

                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut } }

                Text {
                    anchors.centerIn: parent
                    text: "⌕"
                    color: shellState.paletteOpen ? Theme.primary : Theme.textSecondary
                    font.pixelSize: Theme.touchMode ? 22 : 18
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
                visible: configService.panelShowPinnedApps || configService.panelShowRunningApps
                width: 1
                height: 22
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.borderSubtle
            }
        }

        // Center/Left-aligned App Dock Region (bounded cleanly between leftControls & rightRow)
        Item {
            id: appRegion
            anchors.left: leftControls.right
            anchors.leftMargin: 6
            anchors.right: rightRow.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: Math.min(parent.height - 8, 52)
            clip: true

            Row {
                id: appDockRow
                height: parent.height
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: panel.centerIcons ? parent.horizontalCenter : undefined
                anchors.left: panel.centerIcons ? undefined : parent.left
                spacing: 6

                // Pinned applications
                Row {
                    id: pinnedRow
                    visible: configService.panelShowPinnedApps
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Repeater {
                        model: appIndex.pinnedAppEntries(configService.pinnedApps)
                        delegate: Rectangle {
                            required property var modelData
                            width: Math.min(panel.height - 10, Theme.touchTarget)
                            height: Math.min(appRegion.height, Theme.touchTarget)
                            radius: Theme.radiusMd
                            color: pinMouse.containsMouse ? Theme.bgSurfaceHover : "transparent"
                            scale: pinMouse.pressed ? Theme.pressScale : (pinMouse.containsMouse && Theme.motionActive ? 1.06 : 1.0)

                            Behavior on scale {
                                NumberAnimation {
                                    duration: Theme.animInstant
                                    easing.type: Theme.easeSpring
                                    easing.overshoot: Theme.springOvershoot * 0.55
                                }
                            }
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }

                            AppIcon {
                                anchors.centerIn: parent
                                iconName: modelData.icon || "application-x-executable"
                                size: Math.max(22, Math.min(Theme.iconDock, panel.height - 26))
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
                    visible: configService.panelShowPinnedApps && configService.panelShowRunningApps && windowManager.windows.length > 0
                    width: 1
                    height: 22
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.borderSubtle
                }

                // Scrollable running Openbox application windows
                ListView {
                    id: windowStrip
                    visible: configService.panelShowRunningApps
                    orientation: ListView.Horizontal
                    anchors.verticalCenter: parent.verticalCenter
                    height: Math.min(appRegion.height, Theme.touchTarget)
                    width: Math.max(0, Math.min(
                        contentWidth,
                        appRegion.width - (configService.panelShowPinnedApps ? (pinnedRow.implicitWidth + 12) : 0)
                    ))
                    spacing: 5
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: windowManager.windows

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isActive: !!modelData.active
                        readonly property bool isMinimized: !!modelData.minimized
                        readonly property bool isUrgent: !!modelData.urgent

                        height: windowStrip.height
                        width: configService.showWindowLabels ? 168 : Math.max(Theme.touchTarget, windowStrip.height)
                        radius: Theme.radiusMd
                        color: {
                            if (isUrgent) return Theme.warningSoft
                            if (isActive) return Theme.dockChipActive
                            if (winMouse.containsMouse) return Theme.bgSurfaceHover
                            return Theme.dockChipIdle
                        }
                        scale: winMouse.pressed ? Theme.pressScale : 1.0

                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut } }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: configService.showWindowLabels ? 11 : 0
                            anchors.rightMargin: configService.showWindowLabels ? 11 : 0
                            spacing: configService.showWindowLabels ? 9 : 0

                            AppIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.horizontalCenter: configService.showWindowLabels ? undefined : parent.horizontalCenter
                                iconName: modelData.iconName || "application-x-executable"
                                size: Math.max(20, Math.min(Theme.iconLg, panel.height - 28))
                                opacity: isMinimized ? 0.55 : 1.0
                            }

                            Text {
                                visible: configService.showWindowLabels
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(0, parent.width - 34)
                                text: modelData.title || modelData.wmClass || "Window"
                                color: isActive ? Theme.textPrimary : (isMinimized ? Theme.textMuted : Theme.textSecondary)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSm
                                font.weight: isActive ? Font.DemiBold : Font.Normal
                                elide: Text.ElideRight
                            }
                        }

                        // Elegant iPadOS-inspired active indicator pill
                        Rectangle {
                            visible: configService.panelShowActiveIndicator
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 3
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: isActive ? 26 : (isMinimized ? 8 : 14)
                            height: 3
                            radius: 2
                            color: isUrgent ? Theme.warning : (isActive ? Theme.primary : Theme.textMuted)
                            opacity: isActive ? 1.0 : 0.72

                            Behavior on width {
                                NumberAnimation {
                                    duration: Theme.animFast
                                    easing.type: Theme.easeSpring
                                    easing.overshoot: Theme.springOvershoot * 0.5
                                }
                            }
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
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
            }
        }

        // Right cluster: Workspaces + Tray + OSK + Status Cluster + Clock + Notification Bell
        Row {
            id: rightRow
            anchors.right: parent.right
            anchors.rightMargin: panel.isFloating ? 12 : 10
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 8
            spacing: 6

            // Workspace switcher
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Repeater {
                    model: windowManager.workspaces
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isCurrent: !!modelData.active
                        readonly property bool occupied: (modelData.windowCount || 0) > 0

                        width: isCurrent ? 36 : (Theme.touchMode ? 32 : 24)
                        height: Math.min(panel.height - 14, Theme.touchMode ? 34 : 24)
                        radius: 8
                        color: isCurrent
                            ? Theme.primary
                            : (wsMouse.containsMouse ? Theme.bgSurfaceHover : (occupied ? Theme.dockChipOccupied : Theme.dockChipEmpty))
                        scale: wsMouse.pressed ? Theme.pressScale : 1.0

                        Behavior on width { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easeOut } }
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        Behavior on scale { NumberAnimation { duration: Theme.animInstant } }

                        Text {
                            anchors.centerIn: parent
                            text: String((modelData.index || 0) + 1)
                            color: isCurrent ? Theme.textOnPrimary : (occupied ? Theme.textPrimary : Theme.textMuted)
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
                        width: Theme.touchMode ? 40 : 30
                        height: Math.min(panel.height - 10, Theme.touchMode ? 42 : 32)
                        radius: Theme.radiusSm
                        color: trayMouse.containsMouse ? Theme.bgSurfaceHover : "transparent"

                        AppIcon {
                            anchors.centerIn: parent
                            iconName: modelData.iconName || "application-x-executable"
                            size: Theme.iconSm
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

            // On-Screen Keyboard toggle button
            Rectangle {
                visible: keyboardService.available
                width: Theme.touchMode ? 42 : 34
                height: Math.min(panel.height - 10, Theme.touchMode ? 42 : 34)
                radius: Theme.radiusMd
                anchors.verticalCenter: parent.verticalCenter
                color: keyboardService.visible
                    ? Theme.primarySoft
                    : (kbdMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")
                scale: kbdMouse.pressed ? Theme.pressScale : 1.0

                Behavior on scale { NumberAnimation { duration: Theme.animInstant } }

                AppIcon {
                    anchors.centerIn: parent
                    iconName: "input-keyboard"
                    size: Theme.iconSm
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
                height: Math.min(panel.height - 10, Theme.controlHeight)
                width: statusRow.implicitWidth + 20
                radius: Theme.radiusMd
                anchors.verticalCenter: parent.verticalCenter
                color: shellState.controlCenterOpen
                    ? Theme.primarySoft
                    : (statusMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")
                border.width: shellState.controlCenterOpen ? 1 : 0
                border.color: Theme.primary
                scale: statusMouse.pressed ? Theme.pressScale : 1.0

                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                Behavior on scale { NumberAnimation { duration: Theme.animInstant } }

                Row {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 9

                    AppIcon {
                        iconName: networkService.statusIcon
                        size: Theme.iconSm
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    AppIcon {
                        visible: bluetoothService.available && bluetoothService.powered
                        iconName: "bluetooth-active"
                        size: Math.max(15, Theme.iconSm - 2)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    AppIcon {
                        iconName: audioService.volumeIcon
                        size: Theme.iconSm
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Row {
                        visible: powerService.hasBattery
                        spacing: 4
                        anchors.verticalCenter: parent.verticalCenter

                        AppIcon {
                            iconName: powerService.batteryIcon
                            size: Theme.iconSm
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
                height: Math.min(panel.height - 8, Theme.touchTarget)
                width: clockCol.implicitWidth + 16
                radius: Theme.radiusMd
                anchors.verticalCenter: parent.verticalCenter
                color: clockMouse.containsMouse ? Theme.bgSurfaceHover : "transparent"

                Column {
                    id: clockCol
                    anchors.centerIn: parent
                    spacing: 0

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
                        font.pixelSize: Theme.fontXs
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
                width: Theme.controlHeight
                height: Math.min(panel.height - 10, Theme.controlHeight)
                radius: Theme.radiusMd
                anchors.verticalCenter: parent.verticalCenter
                color: shellState.notificationsOpen
                    ? Theme.primarySoft
                    : (bellMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")
                border.width: shellState.notificationsOpen ? 1 : 0
                border.color: Theme.primary
                scale: bellMouse.pressed ? Theme.pressScale : 1.0

                Behavior on scale { NumberAnimation { duration: Theme.animInstant } }

                AppIcon {
                    anchors.centerIn: parent
                    iconName: notificationService.doNotDisturb
                        ? "notifications-disabled"
                        : "preferences-desktop-notification-bell"
                    size: Theme.iconSm
                    opacity: notificationService.doNotDisturb ? 0.65 : 1.0
                }

                Rectangle {
                    visible: notificationService.unreadCount > 0 && !notificationService.doNotDisturb
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 5
                    anchors.rightMargin: 5
                    width: Math.max(16, badgeTxt.implicitWidth + 6)
                    height: 16
                    radius: 8
                    color: Theme.primary

                    Text {
                        id: badgeTxt
                        anchors.centerIn: parent
                        text: notificationService.unreadCount > 9 ? "9+" : String(notificationService.unreadCount)
                        color: Theme.textOnPrimary
                        font.pixelSize: 10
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

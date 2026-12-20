import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window
import KraneNext

Window {
    id: sidebar
    width: 420
    property bool isOpen: shellState.notificationsOpen
    property bool closing: false
    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    title: "Krane Next Notification Center"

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
            windowManager.configureOverlayWindow(sidebar, true, true, "sidebar")
            requestActivate()
            sidebarBody.opacity = 1.0
            sidebarSlide.x = 0
        } else if (visible) {
            if (!Theme.motionActive) {
                visible = false
                return
            }
            closing = true
            sidebarBody.opacity = 0.0
            sidebarSlide.x = 48
            closeTimer.interval = Theme.animFast + 10
            closeTimer.restart()
        }
    }

    Timer {
        id: closeTimer
        repeat: false
        onTriggered: {
            sidebar.closing = false
            sidebar.visible = false
        }
    }

    Rectangle {
        id: sidebarBody
        anchors.fill: parent
        color: windowManager.compositorActive ? Theme.bgPanel : Theme.bgPanelOpaque
        opacity: 0.0

        transform: Translate {
            id: sidebarSlide
            x: 48
            Behavior on x {
                NumberAnimation { duration: sidebar.closing ? Theme.animFast : Theme.animSheet; easing.type: sidebar.closing ? Theme.easeIn : Theme.easeEmphasized }
            }
        }
        Behavior on opacity {
            NumberAnimation { duration: sidebar.closing ? Theme.animFast : Theme.animNormal; easing.type: Theme.easeOut }
        }

        // Swipe right to dismiss Notification Center
        DragHandler {
            target: null
            xAxis.enabled: true
            yAxis.enabled: false
            onActiveChanged: {
                if (!active && translation.x > 64) {
                    shellState.closeAllPopups()
                }
            }
        }

        Rectangle {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            width: 1
            color: Theme.borderStrong
        }

        Column {
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceMd

            Row {
                width: parent.width
                spacing: 8

                Column {
                    width: parent.width - 130
                    spacing: 1

                    Text {
                        text: "Notifications"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXl
                        font.weight: Font.DemiBold
                    }

                    Text {
                        text: notificationService.unreadCount === 0
                            ? "All caught up"
                            : notificationService.unreadCount + " active"
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }

                ActionButton {
                    text: "Clear"
                    visible: notificationService.unreadCount > 0
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: notificationService.clearAll()
                }
            }

            // Explicit daemon conflict / D-Bus status banner when unavailable
            Rectangle {
                visible: !notificationService.serverActive && notificationService.lastError.length > 0
                width: parent.width
                implicitHeight: warnText.implicitHeight + 14
                radius: Theme.radiusSm
                color: Theme.dangerSoft
                border.width: 1
                border.color: Theme.danger

                Text {
                    id: warnText
                    anchors.fill: parent
                    anchors.margins: 8
                    text: notificationService.lastError
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    wrapMode: Text.Wrap
                }
            }

            // Do Not Disturb banner toggle
            Rectangle {
                width: parent.width
                height: Theme.touchMode ? 54 : 46
                radius: Theme.radiusMd
                color: configService.doNotDisturb ? Theme.primarySoft : Theme.bgCard
                border.width: 1
                border.color: configService.doNotDisturb ? Theme.primary : Theme.borderSubtle

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 12

                    AppIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        iconName: configService.doNotDisturb ? "notifications-disabled" : "preferences-desktop-notification-bell"
                        size: Theme.iconMd
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 108
                        text: configService.doNotDisturb ? "Do Not Disturb is on" : "Do Not Disturb"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: Font.Medium
                    }

                    SettingSwitch {
                        anchors.verticalCenter: parent.verticalCenter
                        checked: configService.doNotDisturb
                        onToggled: (v) => configService.doNotDisturb = v
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: configService.doNotDisturb = !configService.doNotDisturb
                }
            }

            // Empty state
            Item {
                visible: notificationService.history.length === 0
                width: parent.width
                height: Math.max(120, parent.height - y - 56)

                Column {
                    anchors.centerIn: parent
                    spacing: 8

                    AppIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        iconName: "preferences-desktop-notification-bell"
                        size: 42
                        opacity: 0.35
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "No notifications"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                    }
                }
            }

            // History list
            ListView {
                visible: notificationService.history.length > 0
                width: parent.width
                height: Math.max(120, parent.height - y - 56)
                clip: true
                spacing: 8
                model: notificationService.history

                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                delegate: Rectangle {
                    id: notifCard
                    required property var modelData
                    width: ListView.view.width
                    implicitHeight: cardCol.implicitHeight + 24
                    radius: Theme.radiusLg
                    color: Theme.bgCard
                    border.width: 1
                    border.color: (modelData.urgency || 1) >= 2 ? Theme.danger : Theme.borderSubtle

                    Column {
                        id: cardCol
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 6

                        Row {
                            width: parent.width
                            spacing: 8

                            AppIcon {
                                iconName: modelData.appIcon || "preferences-desktop-notification-bell"
                                size: Theme.iconSm
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                width: parent.width - 104
                                text: modelData.appName || "System"
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: modelData.timestamp || ""
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.max(11, Theme.fontXs - 1)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: "×"
                                color: Theme.textMuted
                                font.pixelSize: 16
                                anchors.verticalCenter: parent.verticalCenter

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -8
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: notificationService.removeNotification(notifCard.modelData.id)
                                }
                            }
                        }

                        Text {
                            width: parent.width
                            text: modelData.summary || ""
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSm
                            font.weight: Font.DemiBold
                            wrapMode: Text.Wrap
                            textFormat: Text.PlainText
                        }

                        Text {
                            visible: (modelData.body || "").length > 0
                            width: parent.width
                            text: modelData.body || ""
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                            wrapMode: Text.Wrap
                            textFormat: Text.PlainText
                        }

                        Row {
                            visible: (modelData.actions || []).length > 0
                            spacing: 6

                            Repeater {
                                model: modelData.actions || []
                                delegate: ActionButton {
                                    required property var modelData
                                    text: modelData.label || ""
                                    active: true
                                    implicitHeight: 34
                                    onClicked: notificationService.invokeAction(notifCard.modelData.id, modelData.key)
                                }
                            }
                        }
                    }
                }
            }

            // Quick Action Bar
            Row {
                width: parent.width
                spacing: 6

                ActionButton {
                    width: (parent.width - 12) / 3
                    text: "Widgets"
                    active: configService.showWidgets
                    onClicked: configService.showWidgets = !configService.showWidgets
                }
                ActionButton {
                    width: (parent.width - 12) / 3
                    text: "Wallpaper"
                    onClicked: configService.nextWallpaper()
                }
                ActionButton {
                    width: (parent.width - 12) / 3
                    text: "Controls"
                    onClicked: shellState.togglePopup("control")
                }
            }
        }
    }
}

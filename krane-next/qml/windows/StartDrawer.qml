import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window
import KraneNext

Window {
    id: drawer
    width: 440
    height: 560
    visible: shellState.launcherOpen
    color: "transparent"
    // Avoid Qt.Popup override-redirect grabs that can lock X11 touch input
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    title: "Krane Next Start Drawer"

    property string searchQuery: ""
    property string selectedCategory: "All"
    property string confirmPowerAction: ""

    onActiveChanged: {
        if (!active && visible) {
            shellState.closeAllPopups()
        }
    }

    onVisibleChanged: {
        if (visible) {
            windowManager.configureOverlayWindow(drawer, true, true, "popup")
            confirmPowerAction = ""
            requestActivate()
            searchInput.forceActiveFocus()
        } else {
            searchQuery = ""
        }
    }

    GlassCard {
        anchors.fill: parent

        // Touch swipe-down gesture anywhere on drawer header to dismiss
        DragHandler {
            target: null
            xAxis.enabled: false
            yAxis.enabled: true
            onActiveChanged: {
                if (!active && translation.y > 70) {
                    shellState.closeAllPopups()
                }
            }
        }

        Column {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            // Search bar
            Rectangle {
                width: parent.width
                height: Theme.touchMode ? 44 : 40
                radius: Theme.radiusMd
                color: "#22FFFFFF"
                border.width: searchInput.activeFocus ? 1.5 : 1
                border.color: searchInput.activeFocus ? Theme.primary : Theme.borderSubtle

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    spacing: 8

                    Text {
                        text: "⌕"
                        color: Theme.textSecondary
                        font.pixelSize: 16
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    TextInput {
                        id: searchInput
                        width: parent.width - 54
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        clip: true
                        text: drawer.searchQuery
                        onTextChanged: drawer.searchQuery = text

                        Keys.onEscapePressed: shellState.closeAllPopups()
                        Keys.onReturnPressed: {
                            const items = appIndex.filterApps(drawer.searchQuery, drawer.selectedCategory)
                            if (items.length > 0) {
                                appIndex.launchApp(items[0].desktopId)
                                shellState.closeAllPopups()
                            }
                        }

                        Text {
                            visible: parent.text.length === 0
                            text: "Search applications..."
                            color: Theme.textMuted
                            font: parent.font
                        }
                    }

                    Text {
                        visible: drawer.searchQuery.length > 0
                        text: "×"
                        color: Theme.textSecondary
                        font.pixelSize: 18
                        anchors.verticalCenter: parent.verticalCenter

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -8
                            cursorShape: Qt.PointingHandCursor
                            onClicked: drawer.searchQuery = ""
                        }
                    }
                }
            }

            // Pinned Favorites strip (shown when not searching)
            Column {
                visible: drawer.searchQuery.length === 0 && configService.pinnedApps.length > 0
                width: parent.width
                spacing: 6

                Text {
                    text: "PINNED"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 1
                }

                Flickable {
                    width: parent.width
                    height: 62
                    contentWidth: pinRow.implicitWidth
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Row {
                        id: pinRow
                        spacing: 6

                        Repeater {
                            model: appIndex.pinnedAppEntries(configService.pinnedApps)
                            delegate: Rectangle {
                                required property var modelData
                                width: 68
                                height: 62
                                radius: Theme.radiusMd
                                color: favMouse.containsMouse ? Theme.bgSurfaceHover : "#14FFFFFF"

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 4

                                    AppIcon {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        iconName: modelData.icon || "application-x-executable"
                                        size: 26
                                    }

                                    Text {
                                        width: 60
                                        horizontalAlignment: Text.AlignHCenter
                                        text: modelData.name || ""
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: favMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    cursorShape: Qt.PointingHandCursor
                                    onPressAndHold: configService.togglePin(modelData.desktopId)
                                    onClicked: (mouse) => {
                                        if (mouse.button === Qt.RightButton) {
                                            configService.togglePin(modelData.desktopId)
                                        } else {
                                            appIndex.launchApp(modelData.desktopId)
                                            shellState.closeAllPopups()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Category filter strip
            Flickable {
                width: parent.width
                height: Theme.touchMode ? 34 : 28
                contentWidth: catRow.implicitWidth
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Row {
                    id: catRow
                    spacing: 6

                    Repeater {
                        model: appIndex.categories
                        delegate: Rectangle {
                            required property string modelData
                            readonly property bool selected: drawer.selectedCategory === modelData
                            height: Theme.touchMode ? 32 : 26
                            width: catLabel.implicitWidth + 20
                            radius: height / 2
                            color: selected ? Theme.primary : (catMouse.containsMouse ? Theme.bgSurfaceHover : "#16FFFFFF")

                            Text {
                                id: catLabel
                                anchors.centerIn: parent
                                text: modelData
                                color: selected ? "#FFFFFF" : Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                                font.weight: selected ? Font.DemiBold : Font.Normal
                            }

                            MouseArea {
                                id: catMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: drawer.selectedCategory = modelData
                            }
                        }
                    }
                }
            }

            // Scrollable App Grid
            GridView {
                id: appGrid
                width: parent.width
                height: Math.max(120, parent.height - y - 54)
                cellWidth: Math.floor(width / 4)
                cellHeight: 88
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: appIndex.filterApps(drawer.searchQuery, drawer.selectedCategory)

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                delegate: Item {
                    required property var modelData
                    width: appGrid.cellWidth
                    height: appGrid.cellHeight

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: Theme.radiusMd
                        color: tileMouse.containsMouse ? Theme.bgSurfaceHover : "transparent"

                        // App launch MouseArea declared BEFORE pin badge so star click works!
                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onPressAndHold: configService.togglePin(modelData.desktopId)
                            onClicked: (mouse) => {
                                if (mouse.button === Qt.RightButton) {
                                    configService.togglePin(modelData.desktopId)
                                } else {
                                    appIndex.launchApp(modelData.desktopId)
                                    shellState.closeAllPopups()
                                }
                            }
                        }

                        Column {
                            anchors.centerIn: parent
                            width: parent.width - 10
                            spacing: 6

                            AppIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                iconName: modelData.icon || "application-x-executable"
                                size: 32
                            }

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData.name || ""
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                                elide: Text.ElideRight
                                maximumLineCount: 2
                                wrapMode: Text.Wrap
                            }
                        }

                        // Pin toggle badge sits ABOVE tileMouse so taps actually pin/unpin
                        Rectangle {
                            visible: tileMouse.containsMouse || configService.isPinned(modelData.desktopId)
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 2
                            width: Theme.touchMode ? 24 : 18
                            height: Theme.touchMode ? 24 : 18
                            radius: width / 2
                            color: configService.isPinned(modelData.desktopId) ? Theme.primarySoft : "#44000000"

                            Text {
                                anchors.centerIn: parent
                                text: configService.isPinned(modelData.desktopId) ? "★" : "☆"
                                color: configService.isPinned(modelData.desktopId) ? Theme.primary : Theme.textSecondary
                                font.pixelSize: Theme.touchMode ? 12 : 10
                            }

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -3
                                cursorShape: Qt.PointingHandCursor
                                onClicked: configService.togglePin(modelData.desktopId)
                            }
                        }
                    }
                }
            }

            // Footer: Session / LXQt Settings / Lock & Power actions with inline confirmation
            Rectangle {
                width: parent.width
                height: 46
                radius: Theme.radiusMd
                color: "#16FFFFFF"
                border.width: 1
                border.color: Theme.borderSubtle

                Row {
                    visible: drawer.confirmPowerAction.length === 0
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    ActionButton {
                        iconName: "preferences-system"
                        text: "LXQt"
                        horizontalPadding: 8
                        onClicked: {
                            appIndex.launchCommand("lxqt-config")
                            shellState.closeAllPopups()
                        }
                    }
                }

                Row {
                    visible: drawer.confirmPowerAction.length === 0
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    ActionButton {
                        iconName: "system-lock-screen"
                        horizontalPadding: 8
                        onClicked: {
                            shellState.closeAllPopups()
                            powerService.lockScreen()
                        }
                    }
                    ActionButton {
                        iconName: "system-log-out"
                        horizontalPadding: 8
                        onClicked: drawer.confirmPowerAction = "logout"
                    }
                    ActionButton {
                        iconName: "system-suspend"
                        horizontalPadding: 8
                        onClicked: drawer.confirmPowerAction = "suspend"
                    }
                    ActionButton {
                        iconName: "system-reboot"
                        horizontalPadding: 8
                        onClicked: drawer.confirmPowerAction = "reboot"
                    }
                    ActionButton {
                        iconName: "system-shutdown"
                        danger: true
                        horizontalPadding: 8
                        onClicked: drawer.confirmPowerAction = "poweroff"
                    }
                }

                Row {
                    visible: drawer.confirmPowerAction.length > 0
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 148
                        text: "Confirm " + drawer.confirmPowerAction + "?"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                        font.weight: Font.DemiBold
                    }

                    ActionButton {
                        text: "Cancel"
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: drawer.confirmPowerAction = ""
                    }

                    ActionButton {
                        text: "Yes"
                        danger: drawer.confirmPowerAction === "poweroff" || drawer.confirmPowerAction === "reboot"
                        active: true
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: {
                            const act = drawer.confirmPowerAction
                            drawer.confirmPowerAction = ""
                            shellState.closeAllPopups()
                            if (act === "logout") powerService.logOut()
                            else if (act === "suspend") powerService.suspend()
                            else if (act === "reboot") powerService.reboot()
                            else if (act === "poweroff") powerService.powerOff()
                        }
                    }
                }
            }
        }
    }
}

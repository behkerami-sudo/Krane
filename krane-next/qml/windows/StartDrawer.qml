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
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Popup
    title: "Krane Next Start Drawer"

    property string searchQuery: ""
    property string selectedCategory: "All"
    property string confirmPowerAction: ""

    onVisibleChanged: {
        if (visible) {
            windowManager.configureOverlayWindow(drawer, true, true)
            confirmPowerAction = ""
            searchInput.forceActiveFocus()
        } else {
            searchQuery = ""
        }
    }

    GlassCard {
        anchors.fill: parent

        Column {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            // Search bar
            Rectangle {
                width: parent.width
                height: 40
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
                        font.pixelSize: 16
                        anchors.verticalCenter: parent.verticalCenter

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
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

                Row {
                    spacing: 6

                    Repeater {
                        model: appIndex.pinnedAppEntries(configService.pinnedApps)
                        delegate: Rectangle {
                            required property var modelData
                            width: 64
                            height: 60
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
                                    width: 58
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

            // Category filter strip
            Flickable {
                width: parent.width
                height: 28
                contentWidth: catRow.implicitWidth
                clip: true

                Row {
                    id: catRow
                    spacing: 6

                    Repeater {
                        model: appIndex.categories
                        delegate: Rectangle {
                            required property string modelData
                            readonly property bool selected: drawer.selectedCategory === modelData
                            height: 26
                            width: catLabel.implicitWidth + 18
                            radius: 13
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
                height: parent.height - y - 50
                cellWidth: Math.floor(width / 4)
                cellHeight: 84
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

                        // Pin toggle badge on hover
                        Rectangle {
                            visible: tileMouse.containsMouse || configService.isPinned(modelData.desktopId)
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 4
                            width: 18
                            height: 18
                            radius: 9
                            color: configService.isPinned(modelData.desktopId) ? Theme.primarySoft : "#33000000"

                            Text {
                                anchors.centerIn: parent
                                text: configService.isPinned(modelData.desktopId) ? "★" : "☆"
                                color: configService.isPinned(modelData.desktopId) ? Theme.primary : Theme.textSecondary
                                font.pixelSize: 10
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: configService.togglePin(modelData.desktopId)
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

                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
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

            // Footer: Session / LXQt Settings / Power actions with inline confirmation
            Rectangle {
                width: parent.width
                height: 44
                radius: Theme.radiusMd
                color: "#16FFFFFF"
                border.width: 1
                border.color: Theme.borderSubtle

                Row {
                    visible: drawer.confirmPowerAction.length === 0
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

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
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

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

                // Inline power action confirmation bar
                Row {
                    visible: drawer.confirmPowerAction.length > 0
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 140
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

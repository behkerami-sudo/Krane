import QtQuick
import QtQuick.Window
import KraneNext

Window {
    id: palette
    width: 540
    height: Math.min(440, 74 + Math.max(1, resultsList.count) * 52)
    visible: shellState.paletteOpen
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    title: "Krane Next Command Palette"

    property string query: ""
    property var results: []
    property int selectedIndex: 0

    function refreshResults() {
        results = appIndex.commandPaletteResults(query)
        selectedIndex = 0
    }

    function executeItem(item) {
        if (!item) return
        const act = item.action || ""
        shellState.closeAllPopups()

        if (act.startsWith("app:")) {
            appIndex.launchApp(act.slice(4))
        } else if (act === "toggle-control") {
            shellState.togglePopup("control")
        } else if (act === "toggle-notifications") {
            shellState.togglePopup("notifications")
        } else if (act === "toggle-dnd") {
            configService.doNotDisturb = !configService.doNotDisturb
        } else if (act === "rotate-next") {
            displayService.rotateNext()
        } else if (act === "toggle-autorotate") {
            displayService.toggleAutoRotate()
            configService.autoRotate = displayService.autoRotate
        } else if (act === "toggle-keyboard") {
            keyboardService.toggle()
        } else if (act === "lock-screen") {
            powerService.lockScreen()
        } else if (act === "next-wallpaper") {
            configService.nextWallpaper()
        } else if (act === "toggle-widgets") {
            configService.showWidgets = !configService.showWidgets
        } else if (act === "edit-widgets") {
            configService.showWidgets = true
            configService.editWidgets = !configService.editWidgets
        } else if (act === "toggle-mute") {
            audioService.toggleMute()
        } else if (act === "rescan-apps") {
            appIndex.rescan()
            notificationService.pushInternalNotification("Krane Next", "App index refreshed", "Rescanned desktop entries")
        } else if (act.startsWith("copy:")) {
            const val = act.slice(5)
            const copied = appIndex.copyToClipboard(val)
            notificationService.pushInternalNotification(
                "Calculator",
                val,
                copied ? "Copied to clipboard" : "Evaluated result (clipboard unavailable)"
            )
        }
    }

    onActiveChanged: {
        if (!active && visible) {
            shellState.closeAllPopups()
        }
    }

    onVisibleChanged: {
        if (visible) {
            windowManager.configureOverlayWindow(palette, true, true, "popup")
            query = ""
            refreshResults()
            requestActivate()
            input.forceActiveFocus()
        }
    }

    GlassCard {
        anchors.fill: parent

        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            Rectangle {
                width: parent.width
                height: 46
                radius: Theme.radiusMd
                color: "#22FFFFFF"
                border.width: 1.5
                border.color: Theme.primary

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 12
                    spacing: 10

                    Text {
                        text: "⌘"
                        color: Theme.primary
                        font.pixelSize: 16
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    TextInput {
                        id: input
                        width: parent.width - 70
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontLg
                        text: palette.query
                        onTextChanged: {
                            palette.query = text
                            palette.refreshResults()
                        }

                        Keys.onEscapePressed: shellState.closeAllPopups()
                        Keys.onDownPressed: {
                            if (palette.results.length > 0) {
                                palette.selectedIndex = (palette.selectedIndex + 1) % palette.results.length
                                resultsList.positionViewAtIndex(palette.selectedIndex, ListView.Contain)
                            }
                        }
                        Keys.onUpPressed: {
                            if (palette.results.length > 0) {
                                palette.selectedIndex = (palette.selectedIndex - 1 + palette.results.length) % palette.results.length
                                resultsList.positionViewAtIndex(palette.selectedIndex, ListView.Contain)
                            }
                        }
                        Keys.onReturnPressed: {
                            if (palette.results.length > 0) {
                                palette.executeItem(palette.results[palette.selectedIndex])
                            }
                        }

                        Text {
                            visible: parent.text.length === 0
                            text: "Type an app, action, or = math..."
                            color: Theme.textMuted
                            font: parent.font
                        }
                    }

                    Text {
                        text: "ESC"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            ListView {
                id: resultsList
                width: parent.width
                height: parent.height - 54
                clip: true
                model: palette.results
                spacing: 2

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: resultsList.width
                    height: 50
                    radius: Theme.radiusSm
                    color: index === palette.selectedIndex
                        ? Theme.primarySoft
                        : (itemMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")
                    border.width: index === palette.selectedIndex ? 1 : 0
                    border.color: Theme.primaryBorder

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        AppIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            iconName: modelData.icon || "application-x-executable"
                            size: 24
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 96
                            spacing: 1

                            Text {
                                width: parent.width
                                text: modelData.title || ""
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontMd
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: modelData.subtitle || ""
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                                elide: Text.ElideRight
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: (modelData.kind || "app").toUpperCase()
                            color: modelData.kind === "math" ? Theme.accent : Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: palette.selectedIndex = index
                        onClicked: palette.executeItem(modelData)
                    }
                }
            }
        }
    }
}

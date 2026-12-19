import QtQuick
import QtQuick.Window
import KraneNext

Window {
    id: palette
    width: 600
    height: Math.min(500, 86 + Math.max(1, resultsList.count) * 58)
    property bool isOpen: shellState.paletteOpen
    property bool closing: false
    visible: false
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
        } else if (act === "open-settings") {
            shellState.openSettings("appearance")
        } else if (act === "open-settings:panel") {
            shellState.openSettings("panel")
        } else if (act === "open-settings:animations") {
            shellState.openSettings("animations")
        } else if (act === "open-settings:weather") {
            shellState.openSettings("weather")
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

    onIsOpenChanged: {
        if (isOpen) {
            closeTimer.stop()
            closing = false
            visible = true
            windowManager.configureOverlayWindow(palette, true, true, "popup")
            query = ""
            refreshResults()
            requestActivate()
            input.forceActiveFocus()
            palCard.opacity = 1.0
            palCard.scale = 1.0
        } else if (visible) {
            if (!Theme.motionActive) {
                visible = false
                return
            }
            closing = true
            palCard.opacity = 0.0
            palCard.scale = Theme.popupStartScale
            closeTimer.interval = Theme.animFast + 10
            closeTimer.restart()
        }
    }

    Timer {
        id: closeTimer
        repeat: false
        onTriggered: {
            palette.closing = false
            palette.visible = false
        }
    }

    GlassCard {
        id: palCard
        anchors.fill: parent
        opacity: 0.0
        scale: Theme.popupStartScale
        transformOrigin: Item.Top

        Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easeOut } }
        Behavior on scale {
            NumberAnimation {
                duration: palette.closing ? Theme.animFast : Theme.animNormal
                easing.type: palette.closing ? Theme.easeIn : Theme.easeSpring
                easing.overshoot: Theme.springOvershoot * 0.55
            }
        }

        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            Rectangle {
                width: parent.width
                height: Theme.rowHeight + 4
                radius: Theme.radiusMd
                color: Theme.bgCardStrong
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
                        font.pixelSize: Math.max(11, Theme.fontXs - 1)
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
                    height: 56
                    radius: Theme.radiusSm
                    color: index === palette.selectedIndex
                        ? Theme.primarySoft
                        : (itemMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")
                    border.width: index === palette.selectedIndex ? 1 : 0
                    border.color: Theme.primaryBorder

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 14

                        AppIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            iconName: modelData.icon || "application-x-executable"
                            size: Theme.iconLg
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
                            font.pixelSize: Math.max(11, Theme.fontXs - 1)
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

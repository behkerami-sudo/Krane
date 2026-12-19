import QtQuick
import QtQuick.Window
import KraneNext

Window {
    id: toasts
    width: 344
    height: toastCol.implicitHeight
    visible: notificationService.activeToasts.length > 0 && !shellState.notificationsOpen
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.ToolTip | Qt.WindowDoesNotAcceptFocus
    title: "Krane Next Toasts"

    onVisibleChanged: {
        if (visible) {
            windowManager.configureOverlayWindow(toasts, true, true)
        }
    }

    Column {
        id: toastCol
        width: parent.width
        spacing: 8

        Repeater {
            model: notificationService.activeToasts
            delegate: GlassCard {
                required property var modelData
                width: toastCol.width
                implicitHeight: inner.implicitHeight + 20
                border.color: (modelData.urgency || 1) >= 2 ? Theme.danger : Theme.borderStrong

                Column {
                    id: inner
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 4

                    Row {
                        width: parent.width
                        spacing: 8

                        AppIcon {
                            iconName: modelData.appIcon || "preferences-desktop-notification-bell"
                            size: 16
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            width: parent.width - 48
                            text: modelData.appName || "System"
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: "×"
                            color: Theme.textMuted
                            font.pixelSize: 14
                            anchors.verticalCenter: parent.verticalCenter

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: notificationService.dismissToast(modelData.id)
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
                    }

                    Text {
                        visible: (modelData.body || "").length > 0
                        width: parent.width
                        text: modelData.body || ""
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    z: -1
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        notificationService.dismissToast(modelData.id)
                        shellState.togglePopup("notifications")
                    }
                }
            }
        }
    }
}

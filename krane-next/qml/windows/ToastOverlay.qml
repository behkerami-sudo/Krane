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
            windowManager.configureOverlayWindow(toasts, true, true, "notification")
        }
    }

    Column {
        id: toastCol
        width: parent.width
        spacing: 8

        Repeater {
            model: notificationService.activeToasts
            delegate: GlassCard {
                id: toastCard
                required property var modelData
                width: toastCol.width
                implicitHeight: inner.implicitHeight + 20
                border.color: (modelData.urgency || 1) >= 2 ? Theme.danger : Theme.borderStrong

                // Background tap opens notification center (declared BEFORE content, no z:-1 bug!)
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        notificationService.dismissToast(toastCard.modelData.id)
                        shellState.togglePopup("notifications")
                    }
                }

                Behavior on x {
                    NumberAnimation {
                        duration: Theme.animFast
                        easing.type: Theme.easeSpring
                        easing.overshoot: Theme.springOvershoot * 0.5
                    }
                }

                // Touch swipe-right gesture dismisses individual toast
                DragHandler {
                    target: toastCard
                    yAxis.enabled: false
                    xAxis.enabled: true
                    onActiveChanged: {
                        if (!active) {
                            if (toastCard.x > 80) {
                                notificationService.dismissToast(toastCard.modelData.id)
                            }
                            toastCard.x = 0
                        }
                    }
                }

                Column {
                    id: inner
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 5

                    Row {
                        width: parent.width
                        spacing: 8

                        AppIcon {
                            iconName: toastCard.modelData.appIcon || "preferences-desktop-notification-bell"
                            size: Theme.iconSm
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            width: parent.width - 52
                            text: toastCard.modelData.appName || "System"
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                            font.weight: Font.Medium
                            elide: Text.ElideRight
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
                                onClicked: notificationService.dismissToast(toastCard.modelData.id)
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        text: toastCard.modelData.summary || ""
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                        font.weight: Font.DemiBold
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }

                    Text {
                        visible: (toastCard.modelData.body || "").length > 0
                        width: parent.width
                        text: toastCard.modelData.body || ""
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }

                    Row {
                        visible: (toastCard.modelData.actions || []).length > 0
                        spacing: 6

                        Repeater {
                            model: toastCard.modelData.actions || []
                            delegate: ActionButton {
                                required property var modelData
                                text: modelData.label || ""
                                active: true
                                implicitHeight: 34
                                onClicked: notificationService.invokeAction(toastCard.modelData.id, modelData.key)
                            }
                        }
                    }
                }
            }
        }
    }
}

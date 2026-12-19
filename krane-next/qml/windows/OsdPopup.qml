import QtQuick
import QtQuick.Window
import KraneNext

Window {
    id: osd
    width: 264
    height: 56
    property bool isOpen: shellState.osdVisible
    property bool closing: false
    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.ToolTip | Qt.WindowDoesNotAcceptFocus
    title: "Krane Next OSD"

    onIsOpenChanged: {
        if (isOpen) {
            closeTimer.stop()
            closing = false
            visible = true
            windowManager.configureOverlayWindow(osd, true, true, "osd")
            osdCard.opacity = 1.0
            osdCard.scale = 1.0
        } else if (visible) {
            if (!Theme.motionActive) {
                visible = false
                return
            }
            closing = true
            osdCard.opacity = 0.0
            osdCard.scale = Theme.popupStartScale
            closeTimer.interval = Theme.animFast + 10
            closeTimer.restart()
        }
    }

    Timer {
        id: closeTimer
        repeat: false
        onTriggered: {
            osd.closing = false
            osd.visible = false
        }
    }

    GlassCard {
        id: osdCard
        anchors.fill: parent
        radius: 28
        opacity: 0.0
        scale: Theme.popupStartScale
        transformOrigin: Item.Center

        Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easeOut } }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.animFast
                easing.type: osd.closing ? Theme.easeIn : Theme.easeSpring
                easing.overshoot: Theme.springOvershoot * 0.55
            }
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 12

            AppIcon {
                anchors.verticalCenter: parent.verticalCenter
                iconName: shellState.osdIcon || "audio-volume-high"
                size: Theme.iconMd
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 32
                spacing: 5

                Text {
                    text: shellState.osdLabel
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    width: parent.width
                    height: 5
                    radius: 3
                    color: Theme.bgTrack

                    Rectangle {
                        height: parent.height
                        width: Math.max(0, Math.min(1, shellState.osdValue)) * parent.width
                        radius: 3
                        color: Theme.primary

                        Behavior on width { NumberAnimation { duration: Theme.animFast } }
                    }
                }
            }
        }
    }
}

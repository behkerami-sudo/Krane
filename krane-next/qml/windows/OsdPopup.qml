import QtQuick
import QtQuick.Window
import KraneNext

Window {
    id: osd
    width: 248
    height: 54
    visible: shellState.osdVisible
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.ToolTip | Qt.WindowDoesNotAcceptFocus
    title: "Krane Next OSD"

    onVisibleChanged: {
        if (visible) {
            windowManager.configureOverlayWindow(osd, true, true, "osd")
        }
    }

    GlassCard {
        anchors.fill: parent
        radius: 27

        Row {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 12

            AppIcon {
                anchors.verticalCenter: parent.verticalCenter
                iconName: shellState.osdIcon || "audio-volume-high"
                size: 20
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
                    color: "#33FFFFFF"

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

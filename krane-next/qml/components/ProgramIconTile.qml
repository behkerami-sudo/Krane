import QtQuick
import KraneNext

Item {
    id: root
    property var appData: ({})
    property int iconSize: Theme.touchMode ? 56 : 48
    property bool pinned: false
    property bool pinHintMode: false
    property bool showPinBadge: true

    signal launched(string desktopId)
    signal pinToggled(string desktopId)
    signal contextRequested(var app, real localX, real localY)

    width: 128
    height: Theme.touchMode ? 124 : 112

    readonly property string desktopId: (appData && appData.desktopId) ? appData.desktopId : ""
    readonly property string appName: (appData && appData.name) ? appData.name : ""
    readonly property string appIcon: (appData && appData.icon) ? appData.icon : "application-x-executable"

    Rectangle {
        id: hitSurface
        anchors.fill: parent
        anchors.margins: 4
        radius: Theme.radiusMd
        color: tileMouse.containsMouse
            ? Theme.bgControl
            : ((root.pinHintMode && root.pinned) ? Theme.primarySoft : "transparent")
        border.width: (root.pinHintMode && root.pinned) ? 1 : 0
        border.color: Theme.primaryBorder
        scale: tileMouse.pressed ? Theme.pressScale : 1.0

        Behavior on color { ColorAnimation { duration: Theme.animFast } }
        Behavior on scale {
            NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut }
        }

        MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            pressAndHoldInterval: 480
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressAndHold: (mouse) => {
                const pt = tileMouse.mapToItem(root, mouse.x, mouse.y)
                root.contextRequested(root.appData, pt.x, pt.y)
            }
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    const pt = tileMouse.mapToItem(root, mouse.x, mouse.y)
                    root.contextRequested(root.appData, pt.x, pt.y)
                } else if (root.pinHintMode) {
                    root.pinToggled(root.desktopId)
                } else {
                    root.launched(root.desktopId)
                }
            }
        }

        Column {
            anchors.centerIn: parent
            width: parent.width - 14
            spacing: 10

            // Completely flat original artwork — no pedestal, shadow, bevel, or glow
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.iconSize
                height: root.iconSize

                AppIcon {
                    anchors.fill: parent
                    iconName: root.appIcon
                    size: root.iconSize
                }
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.appName
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.Normal
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.Wrap
                lineHeight: 1.15
            }
        }

        // Minimal flat favorite badge (appears cleanly on hover, pinned, or pin mode)
        Rectangle {
            visible: root.showPinBadge && (root.pinned || root.pinHintMode || tileMouse.containsMouse)
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 6
            width: Theme.touchMode ? 24 : 20
            height: Theme.touchMode ? 24 : 20
            radius: width / 2
            color: root.pinned ? Theme.primary : Theme.bgSurfaceElevated
            border.width: root.pinned ? 0 : 1
            border.color: Theme.borderSubtle

            Text {
                anchors.centerIn: parent
                text: root.pinned ? "★" : "☆"
                color: root.pinned ? Theme.textOnPrimary : Theme.textSecondary
                font.pixelSize: Theme.touchMode ? 12 : 10
            }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: root.pinToggled(root.desktopId)
            }
        }
    }
}

import QtQuick
import KraneNext

Rectangle {
    id: root
    property string title: ""
    property string subtitle: ""
    property string iconName: ""
    property bool active: false
    property bool expandable: false
    property bool available: true

    signal toggled()
    signal expandClicked()

    height: Theme.touchMode ? 68 : 58
    radius: Theme.radiusLg
    color: {
        if (!available) return Theme.bgTileDisabled
        if (active) return mainMouse.containsMouse ? Theme.primaryHover : Theme.primary
        return mainMouse.containsMouse ? Theme.bgSurfaceHover : Theme.bgTileInactive
    }
    border.width: 1
    border.color: active ? Theme.primaryBorder : Theme.borderSubtle
    scale: mainMouse.pressed ? Theme.pressScale : 1.0

    Behavior on color {
        ColorAnimation { duration: Theme.animFast }
    }
    Behavior on scale {
        NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeSpring; easing.overshoot: Theme.springOvershoot * 0.5 }
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 8
        spacing: Theme.spaceSm

        Rectangle {
            width: Theme.touchMode ? 40 : 34
            height: Theme.touchMode ? 40 : 34
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            color: root.active ? "#33FFFFFF" : Theme.bgControl

            AppIcon {
                anchors.centerIn: parent
                iconName: root.iconName
                size: Theme.iconTile
                opacity: root.available ? 1.0 : 0.45
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - (Theme.touchMode ? 40 : 34) - (root.expandable ? 50 : 14)
            spacing: 2

            Text {
                width: parent.width
                text: root.title
                color: root.available ? (root.active ? Theme.textOnPrimary : Theme.textPrimary) : Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: root.subtitle.length > 0
                text: root.subtitle
                color: root.active ? Theme.textOnPrimarySubtle : Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                elide: Text.ElideRight
            }
        }

        Rectangle {
            visible: root.expandable
            width: Theme.touchMode ? 40 : 30
            height: Theme.touchMode ? 48 : 34
            radius: Theme.radiusSm
            anchors.verticalCenter: parent.verticalCenter
            color: expandMouse.containsMouse ? (root.active ? "#33FFFFFF" : Theme.bgSurfaceHover) : "transparent"

            Text {
                anchors.centerIn: parent
                text: "›"
                color: root.active ? Theme.textOnPrimary : Theme.textSecondary
                font.pixelSize: 22
                font.weight: Font.Bold
            }

            MouseArea {
                id: expandMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.expandClicked()
            }
        }
    }

    MouseArea {
        id: mainMouse
        anchors.fill: parent
        anchors.rightMargin: root.expandable ? (Theme.touchMode ? 42 : 34) : 0
        enabled: root.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}

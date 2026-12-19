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

    height: Theme.touchMode ? 62 : 56
    radius: Theme.radiusMd
    color: {
        if (!available) return "#401E2530"
        if (active) return mainMouse.containsMouse ? Theme.primaryHover : Theme.primary
        return mainMouse.containsMouse ? Theme.bgSurfaceHover : "#99242C3A"
    }
    border.width: 1
    border.color: active ? "#44FFFFFF" : Theme.borderSubtle

    Behavior on color {
        ColorAnimation { duration: Theme.animFast }
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 6
        spacing: 10

        Rectangle {
            width: 34
            height: 34
            radius: 17
            anchors.verticalCenter: parent.verticalCenter
            color: root.active ? "#33FFFFFF" : "#22FFFFFF"

            AppIcon {
                anchors.centerIn: parent
                iconName: root.iconName
                size: 18
                opacity: root.available ? 1.0 : 0.45
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 34 - (root.expandable ? 44 : 12)
            spacing: 1

            Text {
                width: parent.width
                text: root.title
                color: root.available ? (root.active ? "#FFFFFF" : Theme.textPrimary) : Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: root.subtitle.length > 0
                text: root.subtitle
                color: root.active ? "#D9FFFFFF" : Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                elide: Text.ElideRight
            }
        }

        Rectangle {
            visible: root.expandable
            width: Theme.touchMode ? 36 : 28
            height: Theme.touchMode ? 44 : 32
            radius: Theme.radiusSm
            anchors.verticalCenter: parent.verticalCenter
            color: expandMouse.containsMouse ? "#33FFFFFF" : "transparent"

            Text {
                anchors.centerIn: parent
                text: "›"
                color: root.active ? "#FFFFFF" : Theme.textSecondary
                font.pixelSize: 18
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

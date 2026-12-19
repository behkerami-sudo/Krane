import QtQuick
import KraneNext

Rectangle {
    id: root
    property string text: ""
    property string iconName: ""
    property string glyph: ""
    property bool active: false
    property bool danger: false
    property int iconSize: 18
    property int horizontalPadding: 10
    signal clicked()

    implicitHeight: Theme.touchMode ? 38 : 34
    implicitWidth: contentRow.implicitWidth + horizontalPadding * 2
    radius: Theme.radiusSm

    color: {
        if (mouse.pressed) return danger ? "#44EF5350" : Theme.bgSurfacePressed
        if (active) return danger ? "#33EF5350" : Theme.primarySoft
        if (mouse.containsMouse) return danger ? "#22EF5350" : Theme.bgSurfaceHover
        return "transparent"
    }

    Behavior on color {
        ColorAnimation { duration: Theme.animFast }
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: 6

        AppIcon {
            visible: root.iconName.length > 0
            iconName: root.iconName
            size: root.iconSize
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            visible: root.glyph.length > 0
            text: root.glyph
            color: root.danger ? Theme.danger : (root.active ? Theme.primary : Theme.textPrimary)
            font.family: Theme.fontFamily
            font.pixelSize: Math.max(12, root.iconSize - 2)
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            visible: root.text.length > 0
            text: root.text
            color: root.danger ? Theme.danger : (root.active ? Theme.primary : Theme.textPrimary)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            font.weight: root.active ? Font.DemiBold : Font.Medium
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

import QtQuick
import KraneNext

GlassCard {
    id: root
    property var items: []
    property bool open: false
    signal itemTriggered(string actionId)

    visible: open
    opacity: open ? 1.0 : 0.0
    scale: open ? 1.0 : Theme.popupStartScale
    transformOrigin: Item.TopLeft
    width: 268
    implicitHeight: col.implicitHeight + 14
    z: 999

    Behavior on opacity { NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut } }
    Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut } }

    Column {
        id: col
        anchors.fill: parent
        anchors.margins: 6
        spacing: 2

        Repeater {
            model: root.items
            delegate: Rectangle {
                required property var modelData
                readonly property bool isEnabled: modelData.enabled !== false
                width: col.width
                height: modelData.separator ? 11 : Theme.rowHeight
                color: "transparent"

                Rectangle {
                    visible: !!modelData.separator
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    height: 1
                    color: Theme.borderSubtle
                }

                Rectangle {
                    visible: !modelData.separator
                    anchors.fill: parent
                    radius: Theme.radiusSm
                    color: (isEnabled && rowMouse.containsMouse) ? Theme.bgSurfaceHover : "transparent"

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        AppIcon {
                            visible: !!modelData.icon
                            iconName: modelData.icon || ""
                            size: Theme.iconSm
                            opacity: isEnabled ? 1.0 : 0.45
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: modelData.label || ""
                            color: !isEnabled ? Theme.textMuted : (modelData.danger ? Theme.danger : Theme.textPrimary)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSm
                            elide: Text.ElideRight
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        enabled: isEnabled
                        hoverEnabled: true
                        cursorShape: isEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            root.open = false
                            root.itemTriggered(modelData.id || "")
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import KraneNext

Rectangle {
    id: root
    // Array of { value: "id", label: "Label" }
    property var options: []
    property string currentValue: ""
    signal selected(string value)

    readonly property int count: options.length
    readonly property int selectedIndex: {
        for (let i = 0; i < options.length; ++i) {
            if (options[i].value === currentValue) return i
        }
        return 0
    }

    implicitHeight: Theme.controlHeight
    radius: Theme.radiusMd
    color: Theme.bgControl
    border.width: 1
    border.color: Theme.borderSubtle
    clip: true

    // GPU-friendly sliding highlight pill
    Rectangle {
        visible: root.count > 0
        width: root.count > 0 ? Math.max(0, (root.width - 6) / root.count) : 0
        height: root.height - 6
        y: 3
        x: 3 + root.selectedIndex * width
        radius: Theme.radiusSm
        color: Theme.primary

        Behavior on x {
            NumberAnimation {
                duration: Theme.animFast
                easing.type: Theme.easeOut
            }
        }
    }

    Row {
        anchors.fill: parent
        anchors.margins: 3

        Repeater {
            model: root.options
            delegate: Item {
                required property var modelData
                required property int index
                width: root.count > 0 ? (root.width - 6) / root.count : 0
                height: root.height - 6

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.label || ""
                    color: root.currentValue === modelData.value ? Theme.textOnPrimary : Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: root.currentValue === modelData.value ? Font.DemiBold : Font.Medium
                    elide: Text.ElideRight

                    Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(modelData.value)
                }
            }
        }
    }
}

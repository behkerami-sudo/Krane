import QtQuick
import KraneNext

// Reference B5: Dark square displaying dot-matrix 43,465 figure and stepped activity dot matrix.
RefTile {
    id: root
    widgetId: "activity_dot_grid"
    sizePreset: "small"
    shape: "rect"
    tone: "dark"
    contentPadding: 14

    property string metricText: "43,465"
    readonly property var dotSizes: [
        2.5, 2.5, 2.5, 2.5, 2.5, 9.0,
        5.5, 5.5, 5.5, 6.2, 6.2, 2.0,
        2.0, 2.0, 2.0, 2.0, 2.0, 2.0,
        1.8, 1.8, 1.8, 1.8, 1.8, 1.8
    ]

    Column {
        anchors.fill: parent
        spacing: 14

        DotMatrixText {
            text: root.metricText
            dotColor: "#FFFFFF"
            dotSize: 2.0
            dotStep: 2.75
            thinFont: true
        }

        Grid {
            width: parent.width
            columns: 6
            columnSpacing: Math.max(4, Math.floor((parent.width - 6 * 12) / 5))
            rowSpacing: 12

            Repeater {
                model: root.dotSizes
                delegate: Item {
                    required property real modelData
                    width: 12
                    height: 12

                    Rectangle {
                        anchors.centerIn: parent
                        width: modelData
                        height: modelData
                        radius: modelData / 2
                        color: modelData >= 5.0 ? "#FFFFFF" : (modelData >= 2.2 ? "#6E7077" : "#3E4046")
                    }
                }
            }
        }
    }
}

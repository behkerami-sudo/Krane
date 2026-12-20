import QtQuick
import KraneNext

// Reference D2+E2: Wide white card with SUN-SAT floating 3-dot weekly screen time bars.
RefTile {
    id: root
    widgetId: "weekly_screentime"
    sizePreset: "wide"
    shape: "rect"
    tone: "light"
    contentPadding: 16

    readonly property var weekData: [
        { day: "SUN", time: "9H26", level: 0.92, over: true },
        { day: "MON", time: "9H14", level: 0.90, over: true },
        { day: "TUE", time: "5H35", level: 0.54, over: false },
        { day: "WED", time: "5H16", level: 0.52, over: false },
        { day: "THU", time: "8H11", level: 0.72, over: true },
        { day: "FRI", time: "6H34", level: 0.60, over: true },
        { day: "SAT", time: "9H34", level: 0.92, over: true }
    ]

    Column {
        anchors.fill: parent
        spacing: 8

        // Bar plot area with floating 3-dot horizontal clusters
        Item {
            width: parent.width
            height: parent.height - 38

            Row {
                anchors.fill: parent
                Repeater {
                    model: root.weekData
                    delegate: Item {
                        required property var modelData
                        width: parent.width / 7
                        height: parent.height

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: Math.round((1.0 - modelData.level) * Math.max(4, parent.height - 10))
                            spacing: 2

                            Repeater {
                                model: 3
                                Rectangle {
                                    width: 5.5
                                    height: 5.5
                                    radius: 2.75
                                    color: modelData.over ? "#D71921" : "#151618"
                                }
                            }
                        }
                    }
                }
            }
        }

        // Weekday labels + durations
        Row {
            width: parent.width
            Repeater {
                model: root.weekData
                delegate: Column {
                    required property var modelData
                    width: parent.width / 7
                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.day
                        color: "#A4A7B0"
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.weight: Font.Medium
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.time
                        color: "#7E828B"
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.weight: Font.Medium
                    }
                }
            }
        }
    }
}

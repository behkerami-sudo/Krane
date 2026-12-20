import QtQuick
import KraneNext

// Flat Material geometric Calendar tile (small 1x1 today card, medium 2x1, large 2x2).
WidgetCard {
    id: root
    widgetId: "calendar"

    readonly property bool isTall: sizePreset === "tall" || (width < 220 && height >= 240)
    readonly property bool isSmall: !isTall && (sizePreset === "small" || width < 220)
    readonly property bool isLarge: !isTall && (sizePreset === "large" || height >= 240)

    property string weekdayName: ""
    property string monthName: ""
    property int todayDate: 1
    property int currentYear: 2026
    property int currentMonth: 0
    property var dayCells: []

    function rebuildCalendar() {
        const now = new Date()
        root.todayDate = now.getDate()
        root.currentYear = now.getFullYear()
        root.currentMonth = now.getMonth()
        root.weekdayName = Qt.formatDate(now, "ddd").toUpperCase()
        root.monthName = Qt.formatDate(now, "MMMM")

        const firstDay = new Date(root.currentYear, root.currentMonth, 1).getDay()
        const daysInMonth = new Date(root.currentYear, root.currentMonth + 1, 0).getDate()

        const cells = []
        for (let i = 0; i < firstDay; ++i) cells.push(0)
        for (let d = 1; d <= daysInMonth; ++d) cells.push(d)
        while (cells.length < 35) cells.push(0)
        root.dayCells = cells.slice(0, 42)

        const tomorrow = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1, 0, 0, 5)
        midnightTimer.interval = Math.max(60000, tomorrow.getTime() - now.getTime())
        midnightTimer.restart()
    }

    Component.onCompleted: rebuildCalendar()

    Timer {
        id: midnightTimer
        repeat: false
        running: false
        onTriggered: root.rebuildCalendar()
    }

    // Small (1x1): crisp focused Today badge
    Column {
        visible: root.isSmall
        anchors.centerIn: parent
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.weekdayName
            color: Theme.primary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.Bold
            font.letterSpacing: 1.2
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: String(root.todayDate)
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: 52
            font.weight: Font.Bold
            lineHeight: 0.92
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.monthName.toUpperCase()
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: 10
            font.weight: Font.Bold
            font.letterSpacing: 1
        }
    }

    // Tall (1x2): Today hero header stacked cleanly over compact month grid
    Column {
        visible: root.isTall
        anchors.fill: parent
        spacing: 10

        Column {
            width: parent.width
            spacing: 1

            Text {
                text: root.weekdayName
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Bold
                font.letterSpacing: 1.2
            }
            Text {
                text: String(root.todayDate)
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 54
                font.weight: Font.Bold
                lineHeight: 0.92
            }
            Text {
                width: parent.width
                text: root.monthName + " " + root.currentYear
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.borderSubtle
        }

        Column {
            width: parent.width
            spacing: 4

            Row {
                width: parent.width
                Repeater {
                    model: ["S", "M", "T", "W", "T", "F", "S"]
                    delegate: Text {
                        required property string modelData
                        width: Math.floor(parent.width / 7)
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.weight: Font.Bold
                    }
                }
            }

            Grid {
                width: parent.width
                columns: 7
                rowSpacing: 4

                Repeater {
                    model: root.dayCells
                    delegate: Item {
                        required property int modelData
                        readonly property bool isToday: modelData === root.todayDate
                        width: Math.floor(parent.width / 7)
                        height: 20

                        Rectangle {
                            visible: isToday
                            anchors.centerIn: parent
                            width: 18
                            height: 18
                            radius: 9
                            color: Theme.primary
                        }

                        Text {
                            visible: modelData > 0
                            anchors.centerIn: parent
                            text: String(modelData)
                            color: isToday ? "#FFFFFF" : Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: isToday ? Font.Bold : Font.Normal
                        }
                    }
                }
            }
        }
    }

    // Medium (2x1) & Large (2x2): Today column + geometric mini month grid
    Row {
        visible: !root.isSmall && !root.isTall
        anchors.fill: parent
        spacing: 14

        Column {
            width: root.isLarge ? 96 : 80
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                text: root.weekdayName
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Bold
                font.letterSpacing: 1.1
            }

            Text {
                text: String(root.todayDate)
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: root.isLarge ? 56 : 44
                font.weight: Font.Bold
                lineHeight: 0.92
            }

            Text {
                width: parent.width
                text: root.monthName
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
        }

        Rectangle {
            width: 1
            height: parent.height - 6
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.borderSubtle
        }

        Column {
            width: parent.width - (root.isLarge ? 96 : 80) - 1 - 28
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.isLarge ? 8 : 3

            Row {
                width: parent.width
                Repeater {
                    model: ["S", "M", "T", "W", "T", "F", "S"]
                    delegate: Text {
                        required property string modelData
                        width: Math.floor(parent.width / 7)
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: root.isLarge ? 12 : 10
                        font.weight: Font.Bold
                    }
                }
            }

            Grid {
                width: parent.width
                columns: 7
                rowSpacing: root.isLarge ? 6 : 1

                Repeater {
                    model: root.dayCells
                    delegate: Item {
                        required property int modelData
                        readonly property bool isToday: modelData === root.todayDate
                        width: Math.floor(parent.width / 7)
                        height: root.isLarge ? 26 : 16

                        Rectangle {
                            visible: isToday
                            anchors.centerIn: parent
                            width: root.isLarge ? 24 : 17
                            height: width
                            radius: width / 2
                            color: Theme.primary
                        }

                        Text {
                            visible: modelData > 0
                            anchors.centerIn: parent
                            text: String(modelData)
                            color: isToday ? "#FFFFFF" : Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: root.isLarge ? 12 : 10
                            font.weight: isToday ? Font.Bold : Font.Normal
                        }
                    }
                }
            }
        }
    }
}

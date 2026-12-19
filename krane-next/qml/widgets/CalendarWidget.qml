import QtQuick
import KraneNext

// Native iPadOS-inspired Calendar Widget using shared WidgetCard frame.
// Lightweight pure QML; updates once per day at midnight with zero idle polling.
WidgetCard {
    id: root
    widgetId: "calendar"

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

    Row {
        anchors.fill: parent
        spacing: 14

        // Left column: bold Today summary
        Column {
            width: 82
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                text: root.weekdayName
                color: Theme.danger
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Bold
                font.letterSpacing: 0.8
            }

            Text {
                text: String(root.todayDate)
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(32, Math.round(Theme.fontDisplay * 0.76))
                font.weight: Font.Light
                lineHeight: 0.95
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

        // Subtle vertical divider separating Today from mini month grid
        Rectangle {
            width: 1
            height: parent.height - 6
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.borderSubtle
        }

        // Right column: compact 7-column month grid
        Column {
            width: parent.width - 82 - 1 - 28
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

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
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }
            }

            Grid {
                width: parent.width
                columns: 7
                rowSpacing: 1

                Repeater {
                    model: root.dayCells
                    delegate: Item {
                        required property int modelData
                        readonly property bool isToday: modelData === root.todayDate
                        width: Math.floor(parent.width / 7)
                        height: 15

                        Rectangle {
                            visible: isToday
                            anchors.centerIn: parent
                            width: 17
                            height: 17
                            radius: 8.5
                            color: Theme.primary
                        }

                        Text {
                            visible: modelData > 0
                            anchors.centerIn: parent
                            text: String(modelData)
                            color: isToday ? Theme.textOnPrimary : Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: isToday ? Font.Bold : Font.Normal
                        }
                    }
                }
            }
        }
    }
}

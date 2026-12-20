import QtQuick
import KraneNext

// Reference F4+G4: Wide dark detailed weather card with dot-matrix weather icon and 6-day forecast.
RefTile {
    id: root
    widgetId: "weather_forecast_wide"
    sizePreset: "wide"
    shape: "rect"
    tone: "dark"
    contentPadding: 16
    pressedFeedback: tap.pressed

    readonly property int curTemp: weatherService.hasData ? weatherService.displayTemperature : 30
    readonly property int hiTemp: weatherService.hasData ? weatherService.displayHigh : 35
    readonly property int loTemp: weatherService.hasData ? weatherService.displayLow : 16
    readonly property string cityText: weatherService.hasLocation ? weatherService.city : "Toronto"
    readonly property string condText: weatherService.hasData ? weatherService.conditionLabel : "Partly Cloudy"

    readonly property var forecastDays: [
        { day: "WED", kind: "cloud-sun", hi: "-3°", lo: "-6°" },
        { day: "THU", kind: "cloud-dots", hi: "-1°", lo: "-9°" },
        { day: "FRI", kind: "cloud-dots", hi: "-9°", lo: "-10°" },
        { day: "SAT", kind: "sun-mini", hi: "-4°", lo: "-6°" },
        { day: "SUN", kind: "cloud-dots", hi: "-4°", lo: "-6°" },
        { day: "MON", kind: "sun-mini", hi: "-4°", lo: "-6°" }
    ]

    function dayLabelAt(offset) {
        const d = new Date()
        d.setDate(d.getDate() + offset)
        return Qt.formatDate(d, "ddd").toUpperCase()
    }

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: shellState.openSettings("weather")
    }

    Column {
        anchors.fill: parent
        spacing: 10

        // Top section: dot-matrix condition icon, current temp, H/L, city & condition
        Item {
            width: parent.width
            height: Math.round(parent.height * 0.43)

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                DotMatrixGlyph {
                    kind: weatherService.hasData && weatherService.conditionCategory === "clear" ? "sun-mini" : "cloud-sun"
                    dotColor: "#FFFFFF"
                    mutedColor: "#B7BAC2"
                    size: Math.round(parent.height * 0.92)
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: root.curTemp + "°"
                    color: "#FFFFFF"
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(root.height * 0.25)
                    font.weight: Font.ExtraLight
                    anchors.verticalCenter: parent.verticalCenter
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: "H " + root.hiTemp + "°"
                        color: "#A3A7B0"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }
                    Text {
                        text: "L " + root.loTemp + "°"
                        color: "#A3A7B0"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }
                }
            }

            Column {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    anchors.right: parent.right
                    text: root.cityText
                    color: "#E4E6EB"
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
                Text {
                    anchors.right: parent.right
                    text: root.condText
                    color: "#9397A0"
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Normal
                }
            }
        }

        // Bottom 6-day dot-matrix forecast row
        Row {
            width: parent.width
            height: parent.height * 0.48

            Repeater {
                model: root.forecastDays
                delegate: Column {
                    required property var modelData
                    required property int index
                    width: parent.width / 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: weatherService.hasData ? root.dayLabelAt(index + 1) : modelData.day
                        color: "#9CA0A9"
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.weight: Font.Medium
                        font.letterSpacing: 0.4
                    }

                    DotMatrixGlyph {
                        anchors.horizontalCenter: parent.horizontalCenter
                        kind: modelData.kind
                        dotColor: "#F2F3F6"
                        mutedColor: "#8A8E96"
                        size: 20
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: weatherService.hasData ? (root.hiTemp - (index % 3)) + "°" : modelData.hi
                        color: "#EAECEF"
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.weight: Font.Medium
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: weatherService.hasData ? (root.loTemp - (index % 2)) + "°" : modelData.lo
                        color: "#7E828B"
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                    }
                }
            }
        }
    }
}

import QtQuick
import KraneNext

// Flat Material geometric Weather tile with animated QML+SVG WeatherIcon.
// Supports small (1x1), medium (2x1), and large (2x2) modular grid sizes.
WidgetCard {
    id: root
    widgetId: "weather"
    resizable: true
    pressedFeedback: cardTap.pressed

    readonly property bool isSmall: sizePreset === "small" || width < 220
    readonly property bool isLarge: sizePreset === "large" || height >= 240

    MouseArea {
        id: cardTap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: shellState.openSettings("weather")
    }

    // STATE 1: No city configured yet
    Column {
        visible: !weatherService.hasLocation
        anchors.centerIn: parent
        width: parent.width
        spacing: 8

        WeatherIcon {
            condition: "few-clouds"
            size: root.isSmall ? 46 : 54
            active: root.visible && !weatherService.hasLocation
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.isSmall ? "Set City" : "Tap to choose a city"
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            font.weight: Font.Medium
        }
    }

    // STATE 2: Initial loading
    Column {
        visible: weatherService.hasLocation && !weatherService.hasData && weatherService.loading
        anchors.centerIn: parent
        width: parent.width
        spacing: 6

        WeatherIcon {
            condition: "scattered-clouds"
            size: 44
            active: root.visible && weatherService.loading
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Updating…"
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    // STATE 3: Error without cached data
    Column {
        visible: weatherService.hasLocation && !weatherService.hasData && !weatherService.loading
        anchors.centerIn: parent
        width: parent.width
        spacing: 8

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: weatherService.lastError.length > 0 ? weatherService.lastError : "Weather unavailable"
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }

        ActionButton {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Retry"
            active: true
            implicitHeight: 34
            onClicked: weatherService.refresh(true)
        }
    }

    // STATE 4A: Small (1x1) compact tile
    Column {
        visible: weatherService.hasLocation && weatherService.hasData && root.isSmall
        anchors.fill: parent
        spacing: 4

        Text {
            width: parent.width
            text: weatherService.city.toUpperCase()
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: 10
            font.weight: Font.Bold
            font.letterSpacing: 1
            elide: Text.ElideRight
        }

        WeatherIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            condition: weatherService.conditionCategory
            size: 52
            active: root.visible && weatherService.hasData && root.isSmall
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: weatherService.displayTemperature + "°"
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: 30
            font.weight: Font.Bold
            lineHeight: 0.95
        }
    }

    // STATE 4B: Medium (2x1) & Large (2x2) tile
    Column {
        visible: weatherService.hasLocation && weatherService.hasData && !root.isSmall
        anchors.fill: parent
        spacing: root.isLarge ? 12 : 6

        // Top row: city + refresh
        Item {
            width: parent.width
            height: 22

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                width: parent.width - 28

                Text {
                    text: weatherService.city.toUpperCase()
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.Bold
                    font.letterSpacing: 1.1
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, parent.width - (weatherService.isStale ? 62 : 0))
                    anchors.verticalCenter: parent.verticalCenter
                }

                Rectangle {
                    visible: weatherService.isStale
                    width: staleLbl.implicitWidth + 10
                    height: 18
                    radius: 4
                    color: Theme.warningSoft
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        id: staleLbl
                        anchors.centerIn: parent
                        text: "CACHED"
                        color: Theme.warning
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.weight: Font.Bold
                    }
                }
            }

            Item {
                width: 24
                height: 24
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.editMode

                Text {
                    anchors.centerIn: parent
                    text: "↻"
                    color: refreshMouse.containsMouse ? Theme.primary : Theme.textMuted
                    font.pixelSize: 16
                    transformOrigin: Item.Center

                    RotationAnimation on rotation {
                        from: 0; to: 360
                        duration: 900
                        loops: Animation.Infinite
                        running: root.visible && weatherService.loading && Theme.motionActive
                    }
                }

                MouseArea {
                    id: refreshMouse
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: weatherService.refresh(true)
                }
            }
        }

        // Main temperature + animated SVG weather icon
        Item {
            width: parent.width
            height: root.isLarge ? 96 : 68

            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - weatherIconItem.width - 10
                spacing: 2

                Text {
                    text: weatherService.displayTemperature + "°"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: root.isLarge ? 60 : 44
                    font.weight: Font.Bold
                    lineHeight: 0.92
                }

                Text {
                    width: parent.width
                    text: weatherService.conditionLabel
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
            }

            WeatherIcon {
                id: weatherIconItem
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                condition: weatherService.conditionCategory
                size: root.isLarge ? 92 : 66
                active: root.visible && weatherService.hasData && !root.isSmall
            }
        }

        // Bottom row: high / low & updated timestamp
        Item {
            visible: configService.weatherShowHighLow || root.isLarge
            width: parent.width
            height: 18

            Text {
                visible: configService.weatherShowHighLow
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "H " + weatherService.displayHigh + "°   L " + weatherService.displayLow + "°"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Medium
            }

            Text {
                visible: weatherService.lastUpdatedText.length > 0
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: (weatherService.isStale ? "Offline · " : "") + weatherService.lastUpdatedText
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(10, Theme.fontXs - 1)
            }
        }

        // Expanded large-tile metrics
        Rectangle {
            visible: root.isLarge
            width: parent.width
            height: 1
            color: Theme.borderSubtle
        }

        Grid {
            visible: root.isLarge
            width: parent.width
            columns: 3
            columnSpacing: 10

            Column {
                spacing: 2
                Text { text: "FEELS LIKE"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                Text { text: weatherService.displayFeelsLike + "°"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.weight: Font.DemiBold }
            }
            Column {
                spacing: 2
                Text { text: "HUMIDITY"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                Text { text: weatherService.humidity + "%"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.weight: Font.DemiBold }
            }
            Column {
                spacing: 2
                Text { text: "WIND"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                Text { text: Math.round(weatherService.windKmh) + " km/h"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.weight: Font.DemiBold }
            }
        }
    }
}

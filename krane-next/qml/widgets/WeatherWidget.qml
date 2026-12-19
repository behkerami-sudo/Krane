import QtQuick
import KraneNext

// iPadOS-inspired lightweight desktop/tablet Weather Widget on shared WidgetCard base.
// Supports 3 density tiers (compact, standard, expanded), edit-mode drag & resize,
// offline cached display, loading/error states, and automatic animation pause when hidden.
WidgetCard {
    id: root
    widgetId: "weather"
    resizable: true
    pressedFeedback: cardTap.pressed

    readonly property bool isCompact: width < 240 || height < 126
    readonly property bool isExpanded: width >= 320 && height >= 166
    readonly property string unitSuffix: weatherService.unit === "F" ? "°F" : "°C"

    // Tap background to open Krane Settings -> Weather
    MouseArea {
        id: cardTap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: shellState.openSettings("weather")
    }

    // STATE 1: No city selected yet
    Column {
        visible: !weatherService.hasLocation
        anchors.centerIn: parent
        width: parent.width
        spacing: 8

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10

            WeatherIcon {
                condition: "partly-cloudy"
                size: 46
                active: root.visible && !weatherService.hasLocation
                anchors.verticalCenter: parent.verticalCenter
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Text {
                    text: "Weather"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.DemiBold
                }
                Text {
                    text: "Tap to choose a city"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }
        }
    }

    // STATE 2: Loading first fetch (no cached data yet)
    Row {
        visible: weatherService.hasLocation && !weatherService.hasData && weatherService.loading
        anchors.centerIn: parent
        spacing: 10

        WeatherIcon {
            condition: "cloudy"
            size: 40
            active: root.visible && weatherService.loading
            anchors.verticalCenter: parent.verticalCenter
            opacity: 0.72
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text {
                text: weatherService.city
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.DemiBold
            }
            Text {
                text: "Updating forecast…"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }
    }

    // STATE 3: Error with no cached data
    Column {
        visible: weatherService.hasLocation && !weatherService.hasData && !weatherService.loading
        anchors.centerIn: parent
        width: parent.width
        spacing: 8

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: weatherService.city
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: weatherService.lastError.length > 0 ? weatherService.lastError : "Weather unavailable"
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            width: parent.width
            maximumLineCount: 2
            elide: Text.ElideRight
        }

        ActionButton {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Retry"
            iconName: "view-refresh"
            iconSize: 16
            implicitHeight: 34
            horizontalPadding: 14
            onClicked: weatherService.refresh(true)
        }
    }

    // STATE 4: Live or cached weather forecast
    Column {
        visible: weatherService.hasLocation && weatherService.hasData
        anchors.fill: parent
        spacing: root.isCompact ? 4 : 6

        // Top row: city + optional Cached badge + subtle refresh button
        Item {
            width: parent.width
            height: 20

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                width: parent.width - 28

                Text {
                    text: weatherService.city
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: root.isCompact ? Theme.fontSm : Theme.fontMd
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, parent.width - (weatherService.isStale ? 58 : 0))
                    anchors.verticalCenter: parent.verticalCenter
                }

                Rectangle {
                    visible: weatherService.isStale
                    width: staleLbl.implicitWidth + 10
                    height: 18
                    radius: 5
                    color: Theme.warningSoft
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        id: staleLbl
                        anchors.centerIn: parent
                        text: "Cached"
                        color: Theme.warning
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(10, Theme.fontXs - 1)
                        font.weight: Font.DemiBold
                    }
                }
            }

            // Minimal manual refresh button
            Item {
                width: 24
                height: 24
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.editMode

                Text {
                    anchors.centerIn: parent
                    text: "↻"
                    color: refreshMouse.containsMouse ? Theme.textPrimary : Theme.textMuted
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

        // Main row: temperature + condition on left, animated custom icon on right
        Item {
            width: parent.width
            height: root.isCompact ? 50 : 62

            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - weatherIconItem.width - 8
                spacing: 2

                Text {
                    text: weatherService.displayTemperature + "°"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: root.isCompact ? 34 : (root.isExpanded ? 48 : 42)
                    font.weight: Font.Light
                    lineHeight: 0.95
                }

                Text {
                    visible: !root.isCompact
                    width: parent.width
                    text: weatherService.conditionLabel
                    color: Theme.weatherAccent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }

            WeatherIcon {
                id: weatherIconItem
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                condition: weatherService.conditionCategory
                size: root.isCompact ? 48 : (root.isExpanded ? 70 : 64)
                active: root.visible && weatherService.hasData
            }
        }

        // Bottom row: high / low & optional updated time
        Item {
            visible: configService.weatherShowHighLow || root.isExpanded
            width: parent.width
            height: 18

            Text {
                visible: configService.weatherShowHighLow
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "H " + weatherService.displayHigh + "°  •  L " + weatherService.displayLow + "°"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Medium
            }

            Text {
                visible: weatherService.lastUpdatedText.length > 0 && !root.isCompact
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: (weatherService.isStale ? "Offline • " : "") + weatherService.lastUpdatedText
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(11, Theme.fontXs - 1)
            }
        }

        // Expanded details bar (shown when widget is resized wider/taller)
        Rectangle {
            visible: root.isExpanded
            width: parent.width
            height: 1
            color: Theme.borderSubtle
        }

        Row {
            visible: root.isExpanded
            width: parent.width
            spacing: 12

            Text {
                text: "Feels " + weatherService.displayFeelsLike + "°"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
            Text {
                text: "Humidity " + weatherService.humidity + "%"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
            Text {
                text: Math.round(weatherService.windKmh) + " km/h"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }
    }
}

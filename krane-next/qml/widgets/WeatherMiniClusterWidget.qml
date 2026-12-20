import QtQuick
import KraneNext

// Reference D3: 2x2 micro-circle cluster (Weather cloud dark, Home white, 34° red, °C white).
RefTile {
    id: root
    widgetId: "weather_mini_cluster"
    sizePreset: "small"
    shape: "cluster"
    tone: "light"

    readonly property int gap: 12
    readonly property int cell: Math.floor((width - gap) / 2)
    readonly property int tempVal: weatherService.hasData ? weatherService.displayTemperature : 34

    // Top-left: dark mini cloud circle
    Rectangle {
        x: 0; y: 0; width: root.cell; height: root.cell; radius: root.cell / 2
        color: "#1B1B1D"

        DotMatrixGlyph {
            anchors.centerIn: parent
            kind: "cloud-dots"
            dotColor: "#FFFFFF"
            size: Math.round(root.cell * 0.52)
        }
        MouseArea { anchors.fill: parent; enabled: !root.editMode; cursorShape: Qt.PointingHandCursor; onClicked: shellState.openSettings("weather") }
    }

    // Top-right: white Home Controls circle
    Rectangle {
        x: root.cell + root.gap; y: 0; width: root.cell; height: root.cell; radius: root.cell / 2
        color: "#FFFFFF"
        border.width: 1
        border.color: "#E2E5EB"

        GlyphIcon {
            anchors.centerIn: parent
            name: "home"
            iconColor: "#151618"
            size: 21
        }
        MouseArea { anchors.fill: parent; enabled: !root.editMode; cursorShape: Qt.PointingHandCursor; onClicked: shellState.togglePopup("control-center") }
    }

    // Bottom-left: signature red temperature circle (34°)
    Rectangle {
        x: 0; y: root.cell + root.gap; width: root.cell; height: root.cell; radius: root.cell / 2
        color: "#D71921"

        Text {
            anchors.centerIn: parent
            text: root.tempVal + "°"
            color: "#FFFFFF"
            font.family: Theme.fontFamily
            font.pixelSize: 20
            font.weight: Font.Light
        }
        MouseArea { anchors.fill: parent; enabled: !root.editMode; cursorShape: Qt.PointingHandCursor; onClicked: shellState.openSettings("weather") }
    }

    // Bottom-right: white unit toggle circle (°C / °F)
    Rectangle {
        x: root.cell + root.gap; y: root.cell + root.gap; width: root.cell; height: root.cell; radius: root.cell / 2
        color: "#FFFFFF"
        border.width: 1
        border.color: "#E2E5EB"

        Text {
            anchors.centerIn: parent
            text: configService.weatherUnit === "F" ? "°F" : "°C"
            color: "#151618"
            font.family: Theme.fontFamily
            font.pixelSize: 18
            font.weight: Font.Medium
        }
        MouseArea {
            anchors.fill: parent
            enabled: !root.editMode
            cursorShape: Qt.PointingHandCursor
            onClicked: configService.weatherUnit = (configService.weatherUnit === "F" ? "C" : "F")
        }
    }
}

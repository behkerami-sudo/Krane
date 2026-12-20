import QtQuick
import KraneNext

// Reference I6: White circle featuring bold dark dot-matrix cloud & precipitation icon.
RefTile {
    id: root
    widgetId: "weather_dot_cloud"
    sizePreset: "small"
    shape: "circle"
    tone: "light"
    pressedFeedback: tap.pressed

    readonly property string dotKind: {
        if (!weatherService.hasData) return "cloud-dots"
        const cat = weatherService.conditionCategory
        if (cat === "clear") return "sun-burst"
        if (cat === "few-clouds" || cat === "scattered-clouds") return "cloud-sun"
        return "cloud-dots"
    }

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: shellState.openSettings("weather")
    }

    DotMatrixGlyph {
        anchors.centerIn: parent
        kind: root.dotKind
        dotColor: "#151618"
        mutedColor: "#7A7D85"
        size: Math.round(Math.min(root.width, root.height) * 0.56)
    }
}

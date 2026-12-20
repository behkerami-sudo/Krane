import QtQuick
import KraneNext

// Reference F1: White circular GPS coordinates and altitude badge.
RefTile {
    id: root
    widgetId: "coordinates"
    sizePreset: "small"
    shape: "circle"
    tone: "light"
    contentPadding: 14
    pressedFeedback: tap.pressed

    function formatDms(deg, pos, neg) {
        const hemi = deg >= 0 ? pos : neg
        const abs = Math.abs(deg)
        const d = Math.floor(abs)
        const mFloat = (abs - d) * 60
        const m = Math.floor(mFloat)
        const s = ((mFloat - m) * 60).toFixed(1)
        return d + "°" + (m < 10 ? "0" : "") + m + "'" + s + "\"" + hemi
    }

    readonly property string latStr: weatherService.hasLocation ? formatDms(weatherService.latitude, "N", "S") : "51°30'49.2\"N"
    readonly property string lonStr: weatherService.hasLocation ? formatDms(weatherService.longitude, "E", "W") : "0°05'30.4\"W"
    readonly property string altStr: "108 ft"

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: shellState.openSettings("weather")
    }

    Column {
        anchors.centerIn: parent
        spacing: 10

        Row {
            spacing: 7
            GlyphIcon { name: "coords"; iconColor: "#6B6F77"; size: 13; strokeWidth: 1.5; anchors.verticalCenter: parent.verticalCenter }
            Text { text: root.latStr; color: "#151618"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
        }
        Row {
            spacing: 7
            GlyphIcon { name: "latitude"; iconColor: "#6B6F77"; size: 13; strokeWidth: 1.5; anchors.verticalCenter: parent.verticalCenter }
            Text { text: root.lonStr; color: "#151618"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
        }
        Row {
            spacing: 7
            GlyphIcon { name: "mountain"; iconColor: "#6B6F77"; size: 13; strokeWidth: 1.5; anchors.verticalCenter: parent.verticalCenter }
            Text { text: root.altStr; color: "#151618"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}

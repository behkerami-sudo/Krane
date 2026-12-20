import QtQuick
import KraneNext

// Reference A6+B6: Wide dark flight boarding pass card with dot-matrix itinerary.
RefTile {
    id: root
    widgetId: "flight_card"
    sizePreset: "wide"
    shape: "rect"
    tone: "dark"
    contentPadding: 16

    property string airportLine: "STANSTED AIRPORT"
    property string flightLine: "RYANAIR FLIGHT"
    property string routeLine: "LDN TO BER"
    property string countdownLine: "IN 19 MIN"
    property string footerPlace: "Stansted Airport"
    property string footerTime: "16:45 - 20:15"

    Item {
        anchors.fill: parent

        DotMatrixText {
            anchors.top: parent.top
            anchors.left: parent.left
            text: root.airportLine + "\n" + root.flightLine + "\n" + root.routeLine + "\n" + root.countdownLine
            dotColor: "#DCDFE6"
            dotSize: 1.55
            dotStep: 2.2
            lineGap: 3
            thinFont: true
        }

        Column {
            spacing: 5
            anchors.left: parent.left
            anchors.bottom: parent.bottom

            Row {
                spacing: 6
                GlyphIcon { name: "clock-small"; iconColor: "#A5A8B1"; size: 12; strokeWidth: 1.5; anchors.verticalCenter: parent.verticalCenter }
                Text { text: root.footerPlace; color: "#D4D7DF"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
            }
            Row {
                spacing: 6
                GlyphIcon { name: "clock-small"; iconColor: "#A5A8B1"; size: 12; strokeWidth: 1.5; anchors.verticalCenter: parent.verticalCenter }
                Text { text: root.footerTime; color: "#9C9FA8"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Normal; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}

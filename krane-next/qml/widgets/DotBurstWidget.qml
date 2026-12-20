import QtQuick
import KraneNext

// Reference E3: Dark rounded square with bold symmetrical white dot-matrix burst emblem.
RefTile {
    id: root
    widgetId: "dot_burst"
    sizePreset: "small"
    shape: "rect"
    tone: "dark"
    contentPadding: 14

    DotMatrixGlyph {
        anchors.centerIn: parent
        kind: "sun-burst"
        dotColor: "#FFFFFF"
        size: Math.round(Math.min(root.width, root.height) * 0.56)
    }
}

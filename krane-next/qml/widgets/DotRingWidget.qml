import QtQuick
import KraneNext

// Reference C5: Dark circular badge with bold white hollow dot-matrix diamond ring.
RefTile {
    id: root
    widgetId: "dot_ring"
    sizePreset: "small"
    shape: "circle"
    tone: "dark"
    contentPadding: 14

    DotMatrixGlyph {
        anchors.centerIn: parent
        kind: "diamond-ring"
        dotColor: "#FFFFFF"
        size: Math.round(Math.min(root.width, root.height) * 0.52)
    }
}

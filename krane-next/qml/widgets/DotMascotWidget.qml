import QtQuick
import KraneNext

// Reference F6: White rounded square with dotted smiley phone mascot outline.
RefTile {
    id: root
    widgetId: "dot_mascot"
    sizePreset: "small"
    shape: "rect"
    tone: "light"
    contentPadding: 14

    DotMatrixGlyph {
        anchors.centerIn: parent
        kind: "mascot-phone"
        dotColor: "#151618"
        size: Math.round(Math.min(root.width, root.height) * 0.62)
    }
}

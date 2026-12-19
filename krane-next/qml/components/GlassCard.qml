import QtQuick
import KraneNext

Rectangle {
    id: root
    property bool compositorActive: (typeof windowManager !== "undefined") ? windowManager.compositorActive : true
    property real surfaceOpacity: 1.0
    property bool elevated: true

    color: compositorActive ? Theme.bgSurface : Theme.bgSurfaceSolid
    radius: Theme.radiusLg
    border.width: 1
    border.color: elevated ? Theme.borderStrong : Theme.borderSubtle
    opacity: surfaceOpacity

    // Subtle top specular hairline for clean iPadOS depth without GPU blur
    Rectangle {
        visible: root.elevated && root.radius >= 8
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Math.min(root.radius * 0.65, 20)
        anchors.rightMargin: Math.min(root.radius * 0.65, 20)
        anchors.topMargin: 1
        height: 1
        color: Theme.borderTopHighlight
        opacity: 0.7
    }
}

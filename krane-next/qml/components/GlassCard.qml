import QtQuick
import KraneNext

// Flat Material geometric card surface (zero blur, zero bevel, subtle hairline border).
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
}

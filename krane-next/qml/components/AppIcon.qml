import QtQuick
import QtQuick.Window
import KraneNext

Image {
    id: root
    property string iconName: "application-x-executable"
    property int size: 24

    readonly property real dpr: Math.max(1.0, Screen.devicePixelRatio)
    readonly property int themeRev: configService ? configService.iconThemeRevision : 0

    width: size
    height: size
    sourceSize.width: Math.ceil(size * dpr)
    sourceSize.height: Math.ceil(size * dpr)
    fillMode: Image.PreserveAspectFit
    smooth: true
    mipmap: false
    cache: true
    source: {
        if (!iconName || iconName.length === 0) {
            return "image://icon/application-x-executable?rev=" + themeRev
        }
        if (iconName.startsWith("file://") || iconName.startsWith("image://")) {
            return iconName
        }
        return "image://icon/" + encodeURIComponent(iconName) + "?rev=" + themeRev
    }
}

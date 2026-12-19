import QtQuick

Image {
    id: root
    property string iconName: "application-x-executable"
    property int size: 24

    width: size
    height: size
    sourceSize.width: size * 2
    sourceSize.height: size * 2
    fillMode: Image.PreserveAspectFit
    smooth: true
    mipmap: false
    cache: true
    source: iconName.length > 0
        ? ("image://icon/" + encodeURIComponent(iconName))
        : "image://icon/application-x-executable"
}

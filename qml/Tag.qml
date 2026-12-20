import QtQuick
import QtQuick.Controls

Button {
    id: b
    property bool hot: false
    property bool dark: false
    property color ink: hot || dark ? "#fff8ed" : "#491f31"
    implicitHeight: 35
    implicitWidth: Math.max(34, label.implicitWidth + 24)
    opacity: enabled ? 1 : 0.45
    background: Rectangle {
        radius: 6
        color: b.down ? "#a56b76" : b.hot ? (b.hovered ? "#af113e" : "#ca2452") : b.dark ? "#321e2d" : b.hovered ? "#ffdae1" : "#fffaf3"
        border.color: b.activeFocus ? "#bc8951" : b.hot ? "#a42042" : b.dark ? "#321e2d" : "#e6c6c2"
    }
    contentItem: Text {
        id: label
        text: b.text
        font.pixelSize: 13
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: b.ink
        elide: Text.ElideRight
    }
}

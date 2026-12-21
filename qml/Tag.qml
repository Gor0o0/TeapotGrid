import QtQuick
import QtQuick.Controls
import "NightPalette.js" as Night

Button {
    id: b
    property bool hot: false
    property bool dark: false
    property color ink: hot || dark ? Night.color((typeof win !== "undefined" && win.night === true), "#fff8ed", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#491f31", "ink")
    implicitHeight: 35
    implicitWidth: Math.max(34, label.implicitWidth + 24)
    opacity: enabled ? 1 : 0.45
    background: Rectangle {
        radius: 6
        color: b.down ? Night.color((typeof win !== "undefined" && win.night === true), "#a56b76", "surface") : b.hot ? (b.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#af113e", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#ca2452", "surface")) : b.dark ? Night.color((typeof win !== "undefined" && win.night === true), "#321e2d", "surface") : b.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#ffdae1", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#fffaf3", "surface")
        border.color: b.activeFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#bc8951", "edge") : b.hot ? Night.color((typeof win !== "undefined" && win.night === true), "#a42042", "edge") : b.dark ? Night.color((typeof win !== "undefined" && win.night === true), "#321e2d", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#e6c6c2", "edge")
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

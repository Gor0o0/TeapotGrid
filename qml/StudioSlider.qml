import QtQuick
import QtQuick.Controls
import "NightPalette.js" as Night

Slider {
    id: slider
    hoverEnabled: true
    implicitHeight: 32
    padding: 5
    background: Rectangle {
        x: slider.leftPadding
        y: Math.round((slider.height - height) / 2)
        width: slider.availableWidth
        height: 4
        radius: 2
        color: Night.color((typeof win !== "undefined" && win.night === true), "#ead4ce", "surface")
        Rectangle {
            width: parent.width * slider.visualPosition
            height: parent.height
            radius: 2
            color: Night.color((typeof win !== "undefined" && win.night === true), "#a02a50", "surface")
        }
    }
    handle: Rectangle {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: (slider.height - height) / 2
        implicitWidth: 16
        implicitHeight: 16
        radius: 8
        color: slider.pressed ? Night.color((typeof win !== "undefined" && win.night === true), "#ffc9d1", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#fffaf3", "surface")
        border.width: 2
        border.color: slider.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#d32255", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#92254a", "edge")
        Rectangle {
            anchors.centerIn: parent
            width: 6
            height: 6
            radius: 3
            color: slider.hovered || slider.pressed ? Night.color((typeof win !== "undefined" && win.night === true), "#d32255", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#92254a", "surface")
        }
        Rectangle {
            visible: slider.visualFocus
            anchors.fill: parent
            anchors.margins: -4
            radius: 12
            color: "transparent"
            border.color: Night.color((typeof win !== "undefined" && win.night === true), "#992347", "edge")
            border.width: 2
        }
    }
}

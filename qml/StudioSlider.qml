import QtQuick
import QtQuick.Controls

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
        color: "#ead4ce"
        Rectangle {
            width: parent.width * slider.visualPosition
            height: parent.height
            radius: 2
            color: "#a02a50"
        }
    }
    handle: Rectangle {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: (slider.height - height) / 2
        implicitWidth: 16
        implicitHeight: 16
        radius: 8
        color: slider.pressed ? "#ffc9d1" : "#fffaf3"
        border.width: 2
        border.color: slider.hovered ? "#d32255" : "#92254a"
        Rectangle {
            anchors.centerIn: parent
            width: 6
            height: 6
            radius: 3
            color: slider.hovered || slider.pressed ? "#d32255" : "#92254a"
        }
        Rectangle {
            visible: slider.visualFocus
            anchors.fill: parent
            anchors.margins: -4
            radius: 12
            color: "transparent"
            border.color: "#992347"
            border.width: 2
        }
    }
}

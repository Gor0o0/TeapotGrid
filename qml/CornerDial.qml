import QtQuick
import "NightPalette.js" as Night

// An enamel wheel with a fixed axle and a gold index on the rotating rim.
// No pointer handlers, tab stops or independent animation.
Image {
    id: disc
    source: (win.night ? "DialNight.svg" : "Dial.svg")
    sourceSize: Qt.size(196, 196)
    height: width
    smooth: true
    Accessible.ignored: true

    Rectangle {
        anchors.centerIn: parent
        width: disc.width * .30
        height: width
        radius: width / 2
        color: Night.color((typeof win !== "undefined" && win.night === true), "#451b31", "surface")
        border.width: 1.5
        border.color: Night.color((typeof win !== "undefined" && win.night === true), "#f9cf91", "edge")
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * .44
            height: width
            radius: width / 2
            color: Night.color((typeof win !== "undefined" && win.night === true), "#ffdf9d", "surface")
            border.color: Night.color((typeof win !== "undefined" && win.night === true), "#af673f", "edge")
        }
    }
    Rectangle {
        x: (disc.width - width) / 2
        y: disc.height * .13
        width: disc.width * .095
        height: width
        rotation: 45
        color: Night.color((typeof win !== "undefined" && win.night === true), "#ffebb1", "surface")
        border.color: Night.color((typeof win !== "undefined" && win.night === true), "#812e41", "edge")
        border.width: 1
    }
    Rectangle {
        x: (disc.width - width) / 2
        y: disc.height * .23
        width: 1.6
        height: disc.height * .12
        color: Night.color((typeof win !== "undefined" && win.night === true), "#f7c989", "surface")
    }
}

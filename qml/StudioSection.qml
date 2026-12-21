import QtQuick
import "NightPalette.js" as Night

Item {
    id: title
    property alias text: caption.text
    implicitHeight: 25
    Rectangle { width: parent.width; height: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#dfbeb7", "surface") }
    Rectangle {
        width: 6; height: 6; rotation: 45; color: Night.color((typeof win !== "undefined" && win.night === true), "#a04768", "surface")
        x: 2; y: 12
    }
    Note {
        id: caption
        anchors.fill: parent
        anchors.leftMargin: 15
        anchors.topMargin: 5
        font.pixelSize: 11
        font.bold: true
        font.letterSpacing: .9
        color: Night.color((typeof win !== "undefined" && win.night === true), "#74354e", "ink")
    }
}

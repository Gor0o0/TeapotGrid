import QtQuick
import "NightPalette.js" as Night

Text {
    font.pixelSize: 14
    color: Night.color((typeof win !== "undefined" && win.night === true), "#391e2c", "ink")
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
    textFormat: Text.PlainText
}

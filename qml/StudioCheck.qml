import QtQuick
import QtQuick.Controls
import "NightPalette.js" as Night

CheckBox {
    id: control
    property bool iconOnly: false
    property bool switchAppearance: false
    property bool motion: true
    readonly property int markSize: 20
    readonly property bool animateAppearance: motion && (typeof win === "undefined" || !win.themeChanging)
    hoverEnabled: true
    spacing: 8
    padding: 5
    leftPadding: iconOnly ? 0 : 7
    rightPadding: iconOnly ? 0 : 7
    implicitHeight: Math.max(switchAppearance ? 44 : 34, contentItem.implicitHeight + topPadding + bottomPadding)

    background: Rectangle {
        radius: control.iconOnly ? 4 : 7
        color: !control.enabled ? (control.iconOnly ? "transparent" : Night.color((typeof win !== "undefined" && win.night === true), "#f2e7e1", "surface"))
             : control.down ? Night.color((typeof win !== "undefined" && win.night === true), "#ecc1c7", "surface") : control.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#fbe1df", "surface")
             : control.iconOnly ? "transparent" : control.checked ? Night.color((typeof win !== "undefined" && win.night === true), "#fff0ea", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#fff8f1", "surface")
        border.width: control.visualFocus ? 2 : control.iconOnly ? 0 : 1
        border.color: control.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#722142", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#dab4ad", "edge")
    }

    indicator: Rectangle {
        id: mark
        width: control.switchAppearance ? 42 : control.markSize
        height: control.markSize
        x: control.iconOnly ? (control.width - width) / 2
             : control.switchAppearance ? control.width - width - 10 : control.leftPadding + 1
        y: (control.height - height) / 2
        radius: control.switchAppearance ? 10 : 4
        color: (typeof win !== "undefined" && win.night === true && control.switchAppearance) ? (control.checked ? "#794692" : "#3c355a") : control.checked ? (control.enabled ? Night.color((typeof win !== "undefined" && win.night === true), "#822b4e", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#92707c", "surface"))
             : control.switchAppearance ? Night.color((typeof win !== "undefined" && win.night === true), "#a98791", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#fffaf4", "surface")
        border.color: control.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#742241", "edge") : control.checked ? Night.color((typeof win !== "undefined" && win.night === true), "#722142", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#ad7282", "edge")
        Behavior on color { enabled: control.animateAppearance; ColorAnimation { duration: 125 } }
        Text {
            anchors.centerIn: parent
            visible: !control.switchAppearance && control.checked
            text: "✓"
            color: Night.color((typeof win !== "undefined" && win.night === true), "#fff5db", "ink")
            font.bold: true
            font.pixelSize: 15
        }
        Rectangle {
            visible: control.switchAppearance
            width: 14; height: 14; radius: 7
            y: 3
            x: control.checked ? parent.width - width - 3 : 3
            color: (typeof win !== "undefined" && win.night === true) ? (control.checked ? "#f5d6ef" : "#bdb2d4") : "#fff5db"
            Behavior on x { enabled: control.animateAppearance; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
    }

    contentItem: Text {
        text: control.text
        font: control.font
        color: control.enabled ? Night.color((typeof win !== "undefined" && win.night === true), "#482431", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#795c66", "ink")
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.Wrap
        leftPadding: control.iconOnly ? 0 : control.switchAppearance ? 4 : control.markSize + control.spacing
        rightPadding: control.switchAppearance ? 55 : 0
    }
}

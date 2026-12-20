import QtQuick
import QtQuick.Controls

CheckBox {
    id: control
    property bool iconOnly: false
    property bool switchAppearance: false
    property bool motion: true
    readonly property int markSize: 20
    hoverEnabled: true
    spacing: 8
    padding: 5
    leftPadding: iconOnly ? 0 : 7
    rightPadding: iconOnly ? 0 : 7
    implicitHeight: Math.max(switchAppearance ? 44 : 34, contentItem.implicitHeight + topPadding + bottomPadding)

    background: Rectangle {
        radius: control.iconOnly ? 4 : 7
        color: !control.enabled ? (control.iconOnly ? "transparent" : "#f2e7e1")
             : control.down ? "#ecc1c7" : control.hovered ? "#fbe1df"
             : control.iconOnly ? "transparent" : control.checked ? "#fff0ea" : "#fff8f1"
        border.width: control.visualFocus ? 2 : control.iconOnly ? 0 : 1
        border.color: control.visualFocus ? "#722142" : "#dab4ad"
    }

    indicator: Rectangle {
        id: mark
        width: control.switchAppearance ? 42 : control.markSize
        height: control.markSize
        x: control.iconOnly ? (control.width - width) / 2
             : control.switchAppearance ? control.width - width - 10 : control.leftPadding + 1
        y: (control.height - height) / 2
        radius: control.switchAppearance ? 10 : 4
        color: control.checked ? (control.enabled ? "#822b4e" : "#92707c")
             : control.switchAppearance ? "#a98791" : "#fffaf4"
        border.color: control.visualFocus ? "#742241" : control.checked ? "#722142" : "#ad7282"
        Behavior on color { enabled: control.motion; ColorAnimation { duration: 125 } }
        Text {
            anchors.centerIn: parent
            visible: !control.switchAppearance && control.checked
            text: "✓"
            color: "#fff5db"
            font.bold: true
            font.pixelSize: 15
        }
        Rectangle {
            visible: control.switchAppearance
            width: 14; height: 14; radius: 7
            y: 3
            x: control.checked ? parent.width - width - 3 : 3
            color: "#fff5db"
            Behavior on x { enabled: control.motion; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
    }

    contentItem: Text {
        text: control.text
        font: control.font
        color: control.enabled ? "#482431" : "#795c66"
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.Wrap
        leftPadding: control.iconOnly ? 0 : control.switchAppearance ? 4 : control.markSize + control.spacing
        rightPadding: control.switchAppearance ? 55 : 0
    }
}

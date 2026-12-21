import QtQuick
import QtQuick.Controls

Button {
    id: control
    required property bool closingInstead
    property bool nightMode: false
    text: closingInstead ? qsTr("Закрыть") : qsTr("Пропустить")
    hoverEnabled: true
    implicitWidth: 172
    implicitHeight: 46
    padding: 0

    background: Item {
        scale: control.down ? .97 : 1
        Behavior on scale { NumberAnimation { duration: 85 } }
        Image {
            anchors.fill: parent
            source: "StartupSkipFrame" + (control.nightMode ? "Night" : "Day") + ".svg"
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            color: "transparent"
            radius: 11
            border.color: "#ffe0b9"
            border.width: 1.5
            opacity: control.visualFocus ? .96 : 0
            Behavior on opacity { NumberAnimation { duration: 115 } }
        }
        Rectangle {
            x: 41; y: 7; width: parent.width - 56; height: 28
            radius: 4; color: "#bc7992"
            opacity: control.down ? .23 : (control.hovered ? .14 : 0)
            Behavior on opacity { NumberAnimation { duration: 110 } }
        }
    }

    contentItem: Item {
        Image {
            x: control.hovered ? 17 : 15
            y: 15; width: 16; height: 12
            source: "StartupSkipGlyph.svg"
            visible: !control.closingInstead
            Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        }
        Text {
            x: 43; y: 0; height: 42
            verticalAlignment: Text.AlignVCenter
            text: control.text
            color: control.hovered || control.visualFocus ? "#fff0db" : "#edd1c3"
            font.pixelSize: 13; font.weight: Font.DemiBold
        }
        Rectangle {
            anchors.right: parent.right; anchors.rightMargin: 17
            y: 13; width: 28; height: 17; radius: 4
            border.color: "#8f6675"
            color: control.hovered ? "#6d465a" : "#4b3046"
            visible: !control.closingInstead
            Text {
                anchors.centerIn: parent
                text: "Esc"
                font.pixelSize: 10
                color: "#eac5ae"
            }
        }
    }
}

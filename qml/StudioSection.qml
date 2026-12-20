import QtQuick

Item {
    id: title
    property alias text: caption.text
    implicitHeight: 25
    Rectangle { width: parent.width; height: 1; color: "#dfbeb7" }
    Rectangle {
        width: 6; height: 6; rotation: 45; color: "#a04768"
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
        color: "#74354e"
    }
}

import QtQuick

Item {
    id: dial
    required property real phase
    property bool nightMode: false
    required property bool ready
    required property bool failed
    readonly property bool waiting: !failed && !ready && phase >= 1
    readonly property bool served: !failed && ready && phase >= .92
    readonly property real unit: width / 328
    property real sweep: 0

    height: 90 * unit
    Accessible.role: Accessible.Indicator
    Accessible.name: status.text

    Image {
        anchors.fill: parent
        source: "StartupDialFrame" + (dial.nightMode ? "Night" : "Day") + ".svg"
    }

    Image {
        width: 60 * dial.unit; height: width
        x: 15 * dial.unit; y: 13 * dial.unit
        rotation: dial.waiting ? 360 * dial.sweep : 16 + 268 * dial.phase
        source: "StartupDialHand.svg"
    }

    Text {
        x: 97 * dial.unit; y: 17 * dial.unit
        text: qsTr("◆  З А З Е Р К А Л Ь Е")
        color: dial.nightMode ? "#d4b8ee" : "#f2c4ac"; font.pixelSize: 9 * dial.unit; font.bold: true
    }
    Text {
        id: status
        x: 97 * dial.unit; y: 31 * dial.unit
        width: 196 * dial.unit
        text: dial.failed ? qsTr("Меню не открылось")
            : dial.served ? qsTr("Стол накрыт")
            : dial.waiting ? qsTr("Открываем меню…") : qsTr("Накрываем стол…")
        color: "#ffedda"
        elide: Text.ElideRight
        font.pixelSize: 13.5 * dial.unit
    }

    Item {
        id: meter
        objectName: "startupProgress"
        x: 98 * dial.unit; y: 57 * dial.unit
        width: 190 * dial.unit; height: 9 * dial.unit
        // Travel during serving is decorative. If actual loading outlasts it,
        // switch to an indeterminate sweep instead of freezing at a fake percentage.
        readonly property real fill: dial.failed ? 0
            : dial.phase >= 1 && dial.ready ? 1 : Math.min(.95, dial.phase)
        Rectangle {
            anchors.fill: parent; radius: height / 2
            color: "#221626"; border.color: "#bd8b83"
        }
        Item {
            id: track
            anchors.fill: parent; anchors.margins: 1
            clip: true
            Image {
                id: travelingFill
                x: dial.waiting ? (track.width + width) * dial.sweep - width : 0
                width: dial.waiting ? track.width * .32 : track.width * meter.fill
                anchors.verticalCenter: parent.verticalCenter
                height: track.height
                source: "StartupDialTrack" + (dial.nightMode ? "Night" : "Day") + ".svg"
            }
        }
        Repeater {
            model: 4
            Rectangle {
                required property int index
                x: (index + 1) * meter.width / 5
                y: (index === 0 || index === 3 ? 5 : 4) * dial.unit
                width: 1
                height: meter.height - y
                color: "#f6d2b5"; opacity: .43
            }
        }
        Image {
            id: pointer
            x: Math.max(-1, Math.min(meter.width-width*.63,
                                     track.x+travelingFill.x+travelingFill.width-width*.56))
            anchors.verticalCenter: parent.verticalCenter
            width: 17 * dial.unit; height: 15 * dial.unit
            visible: !dial.failed && (dial.waiting
                ? travelingFill.x + travelingFill.width > 2 && travelingFill.x < track.width
                : meter.fill > .02)
            source: "StartupHeart.svg"
        }
    }

    NumberAnimation on sweep {
        running: dial.visible && dial.waiting
        from: 0; to: 1
        duration: 920; loops: Animation.Infinite
    }
}

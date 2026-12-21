import QtQuick
import QtQuick.Controls
import "NightPalette.js" as Night

// This component is a sibling of the viewport. It never participates in
// canvas geometry, content transforms, hit testing on the page, or export.
Item {
    id: rail
    required property var items
    required property int active
    required property real spare
    required property real footerRoom
    required property real midY
    signal choose(int originalIndex)
    readonly property bool docked: spare < 66
    Repeater {
        model: 2
        Button {
            required property int index
            id: jump
            readonly property bool next: index===1
            readonly property int target: rail.active+(next?1:-1)
            readonly property var entry: rail.active>=0 && target>=0 && target<rail.items.length
                                         ? rail.items[target] : null
            objectName: next ? "nextBackground" : "previousBackground"
            visible: !!entry
            enabled: visible
            focusPolicy: Qt.ClickFocus
            padding: 0
            hoverEnabled: true
            width: rail.docked ? Math.min(69,rail.footerRoom-6) : Math.min(112,rail.spare-12)
            height: rail.docked ? 26 : Math.min(179,Math.round(rail.height*.34))
            x: next ? rail.width-width : 0
            y: rail.docked ? rail.height-28 : Math.round(rail.midY-height/2)
            Accessible.name: (next?qsTr("Следующий фон"):qsTr("Предыдущий фон")) + (entry ? " · "+entry.record.name : "")
            ToolTip.visible: hovered
            ToolTip.delay: 650
            ToolTip.text: Accessible.name
            background: Item {}
            contentItem: Item {
                clip: true
                Rectangle {
                    anchors.fill: parent
                    anchors.rightMargin: jump.next ? -7 : 1
                    anchors.leftMargin: jump.next ? 1 : -7
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#503846", "surface")
                    border.color: jump.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#ffd8dd", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#936b7e", "edge")
                    radius: 7
                    Image {
                        objectName: jump.next ? "nextPhoto" : "previousPhoto"
                        anchors.fill: parent
                        anchors.margins: 3
                        source: jump.visible && jump.entry ? thumb(jump.entry.record) : ""
                        sourceSize: Qt.size(216,216)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        clip: true
                        opacity: jump.hovered ? 1 : .78
                    }
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: rail.docked ? 24 : 36
                    height: width; radius: width/2
                    x: jump.next ? (rail.docked ? 2 : 7) : parent.width-width-(rail.docked ? 2 : 7)
                    color: jump.down ? Night.color((typeof win !== "undefined" && win.night === true), "#87273f", "surface") : jump.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#c41d4d", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#fff8ee", "surface")
                    border.color: Night.color((typeof win !== "undefined" && win.night === true), "#d7adb1", "edge")
                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -2
                        text: jump.next ? "›" : "‹"
                        color: jump.hovered || jump.down ? "white" : Night.color((typeof win !== "undefined" && win.night === true), "#642039", "ink")
                        font.bold: true
                        font.pixelSize: rail.docked ? 21 : 29
                    }
                }
                Rectangle {
                    visible: !rail.docked
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 9
                    width: Math.min(parent.width-8,marker.implicitWidth+12)
                    height: 20; radius: 4
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#e3372532", "surface")
                    Note {
                        id: marker
                        anchors.centerIn: parent
                        width: parent.width-6
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: 11
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#fff5e8", "ink")
                        text: qsTr("Фон ")+(jump.target+1)
                    }
                }
            }
            onClicked: if(entry) rail.choose(entry.originalIndex)
        }
    }
}

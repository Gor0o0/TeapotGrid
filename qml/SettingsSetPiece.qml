import QtQuick

Item {
    id: display
    required property int concept
    property bool roomMode: false
    required property int hoveredSection
    required property bool motionAllowed
    required property var cacheBytes
    required property string cacheLabel
    readonly property real scaleFactor: width/320
    readonly property real capacity: 1048576 * Math.pow(2,Math.max(0,
              Math.ceil(Math.log(Math.max(1,(Number(cacheBytes)||0)/1048576))/Math.LN2)))
    readonly property real level: Math.min(1,Math.max(0,(Number(cacheBytes)||0)/capacity))
    height: width*460/320

    Item {
        width: 320; height: 460
        transformOrigin: Item.TopLeft
        scale: display.scaleFactor
        Image {
            objectName: "settingsEvidenceArt"
            anchors.fill: parent
            visible: display.concept===0
            source: visible ? "RabbitDossier.svg" : ""
        }
        Image {
            objectName: "settingsMirrorArt"
            anchors.fill: parent
            scale: .88; transformOrigin: Item.Top
            visible: display.concept===1
            source: visible ? "LookingGlass29.svg" : ""
        }
        Item {
            visible: display.concept===0
            anchors.fill: parent
            Rectangle {
                x: 85; y: 112; width: 156; height: 32; rotation: -10
                color: "#772342"; radius: 2
                Text {
                    anchors.fill: parent; anchors.leftMargin: 13
                    verticalAlignment: Text.AlignVCenter
                    text: "ДЕЛО  №03"; color: "#fff1d3"
                    font.pixelSize: 17; font.bold: true; font.letterSpacing: 2.2
                }
            }
            Text {
                x: 113; y: 164
                text: "ОБРАЗЕЦ / КЭШ"
                color: "#874252"; font.pixelSize: 12; font.bold: true; font.letterSpacing: 1.65
            }
            // Real measured amplitude, on a scale in powers of two MiB.
            Rectangle {
                x: 134; y: 188; width: 57; height: 129; radius: 11
                color: "#b76876"; opacity: .20
            }
            Rectangle {
                x: 131; y: 185; width: 56; height: 127; radius: 11
                color: "#fff4e8"; border.color: "#a46a73"; border.width: 1.3
                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    anchors.margins: 5; height: parent.height-10
                    color: "#efd9d5"; radius: 6
                    Rectangle {
                        id: liquid
                        objectName: "settingsCacheLevel"
                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                        height: parent.height*display.level
                        radius: Math.min(5,height/2)
                        gradient: Gradient {
                            GradientStop { position: 0; color: "#d35d82" }
                            GradientStop { position: 1; color: "#861943" }
                        }
                        Behavior on height {
                            enabled: display.motionAllowed
                            NumberAnimation { duration: 360; easing.type: Easing.OutCubic }
                        }
                    }
                    Rectangle {
                        x: 5; y: 6; width: 2; height: parent.height-12; radius: 1
                        color: "#fff5ec"; opacity: .8
                    }
                }
            }
            Rectangle {
                x: 128; y: 182; width: 62; height: 8; radius: 3
                color: "#653243"; border.color: "#d69d7f"
            }
            Repeater {
                model: 5
                delegate: Rectangle {
                    required property int index
                    x: 195; y: 194+index*26; width: index%2===0 ? 11 : 6; height: 1
                    color: "#a06a70"; opacity: .8
                }
            }
            Text {
                x: 67; y: 401; width: 211
                text: "Бюро улик"
                color: "#5c2944"; font.pixelSize: 25; font.family: serif; font.bold: true
            }
            Text {
                x: 70; y: 436; width: 198
                text: "БЕЛЫЙ КРОЛИК  /  АРХИВ"
                color: "#8f5365"; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.4
            }
            Text {
                x: 196; y: 268; width: 80
                text: display.cacheLabel
                font.pixelSize: 14; font.bold: true; color: "#6b2b48"; elide: Text.ElideRight
            }
        }
        Item {
            visible: display.concept===1
            anchors.fill: parent
            Repeater {
                model: [Qt.point(126,145),Qt.point(153,204),Qt.point(182,259)]
                delegate: Item {
                    required property point modelData
                    required property int index
                    objectName: "settingsStep"+index
                    readonly property bool lit: display.hoveredSection===index
                    x: 160+(modelData.x-160)*.88-27; y: modelData.y*.88-8; width: 54; height: 16
                    opacity: lit ? 1 : .16
                    Behavior on opacity { enabled: display.motionAllowed; NumberAnimation { duration: 150 } }
                    Rectangle {
                        anchors.centerIn: parent; width: 29; height: 8; radius: 4
                        color: "#ffcb81"; opacity: parent.lit ? .42 : .12
                    }
                    Rectangle {
                        anchors.centerIn: parent; width: parent.lit ? 28 : 9; height: 2; radius: 1
                        color: "#ffe0a2"
                        Behavior on width { enabled: display.motionAllowed; NumberAnimation { duration: 150 } }
                    }
                    Rectangle {
                        anchors.centerIn: parent; width: parent.lit ? 8 : 5; height: width; rotation: 45
                        color: "#ffead0"
                    }
                }
            }
            Text {
                visible: !display.roomMode
                x: 53; y: 388; width: 230
                text: "Зазеркалье"; color: "#5c2944"
                font.family: serif; font.bold: true; font.pixelSize: 25
            }
            Text {
                visible: !display.roomMode
                x: 56; y: 421; width: 260
                text: display.hoveredSection < 0 ? "НАВЕДИ НА РАЗДЕЛ" :
                        ["01  /  ОФОРМЛЕНИЕ","02  /  БИБЛИОТЕКА","03  /  ПАМЯТЬ"][display.hoveredSection]
                color: "#8d4a62"; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.1
            }
        }
    }
}

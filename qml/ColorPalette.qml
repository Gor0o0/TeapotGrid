import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "NightPalette.js" as Night

Popup {
    id: pop
    objectName: "colorPalette"
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    width: Math.min(344, parent ? parent.width-20 : 344)
    padding: 14
    property color working: "#391e2c"
    property int slot: -1
    property var pinned: []
    signal useColor(string value)
    signal pinColor(int index, string value)
    function hexOf(c) {
        const part = v => Math.round(v*255).toString(16).padStart(2,"0")
        return "#"+part(c.r)+part(c.g)+part(c.b)
    }
    function begin(c) {
        working = c
        slot = -1
        open()
    }
    background: Rectangle {
        color: Night.color((typeof win !== "undefined" && win.night === true), "#fff3eb", "surface"); border.color: Night.color((typeof win !== "undefined" && win.night === true), "#af6b82", "edge"); border.width: 2; radius: 11
        Image { anchors.fill: parent; anchors.margins: 3; source: "PickerDamask.svg"; opacity: .07; fillMode: Image.Tile }
    }
    contentItem: ColumnLayout {
        spacing: 7
        RowLayout {
            Layout.fillWidth: true
            Note { text: qsTr("Палитра"); font.pixelSize: 22; font.bold: true; color: Night.color((typeof win !== "undefined" && win.night === true), "#611a37", "ink") }
            Item { Layout.fillWidth: true }
            Rectangle {
                width: 43; height: 24; radius: 6; color: pop.working; border.color: Night.color((typeof win !== "undefined" && win.night === true), "#a16d78", "edge")
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Item {
                Layout.preferredWidth: 116
                Layout.preferredHeight: 116
                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        const ctx=getContext("2d"); const r=Math.min(width,height)/2
                        ctx.clearRect(0,0,width,height)
                        ctx.lineWidth=17
                        for(let i=0;i<360;i+=2){
                            ctx.beginPath(); ctx.strokeStyle=Qt.hsla(i/360,1,.50,1)
                            ctx.arc(r,r,r-11,(i-1)*Math.PI/180,(i+2)*Math.PI/180)
                            ctx.stroke()
                        }
                    }
                }
                Rectangle {
                    anchors.centerIn: parent; width: 68; height: 68; radius: 34
                    color: pop.working; border.color: Night.color((typeof win !== "undefined" && win.night === true), "#a16d78", "edge")
                }
                Rectangle {
                    readonly property real angle: (pop.working.hsvHue < 0 ? 0 : pop.working.hsvHue) * Math.PI*2
                    x: parent.width/2+47*Math.cos(angle)-width/2
                    y: parent.height/2+47*Math.sin(angle)-height/2
                    width: 12; height: 12; radius: 6; color: "transparent"
                    border.width: 2; border.color: Night.color((typeof win !== "undefined" && win.night === true), "#fff9ec", "edge")
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    function choose(mx,my) {
                        const x=mx-width/2, y=my-height/2
                        const r=Math.sqrt(x*x+y*y)
                        if (r<33 || r>65) return
                        const angle=(Math.atan2(y,x)/(2*Math.PI)+1)%1
                        pop.working=Qt.hsva(angle,Math.max(.45,pop.working.hsvSaturation),Math.max(.7,pop.working.hsvValue),1)
                    }
                    onPressed: mouse => choose(mouse.x,mouse.y)
                    onPositionChanged: mouse => { if(pressed) choose(mouse.x,mouse.y) }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Repeater {
                    model: ["R","G","B"]
                    delegate: RowLayout {
                        required property int index
                        required property string modelData
                        Layout.fillWidth: true
                        Note { text: modelData; Layout.preferredWidth: 14; color: Night.color((typeof win !== "undefined" && win.night === true), "#6c2844", "ink"); font.bold: true }
                        StudioSlider {
                            Layout.fillWidth: true; Layout.preferredHeight: 24
                            from: 0; to: 255; stepSize: 1
                            value: Math.round([pop.working.r,pop.working.g,pop.working.b][index]*255)
                            Accessible.name: qsTr("Канал ")+modelData
                            onMoved: {
                                const a=[pop.working.r,pop.working.g,pop.working.b]; a[index]=value/255
                                pop.working=Qt.rgba(a[0],a[1],a[2],1)
                            }
                        }
                        Note {
                            text: Math.round([pop.working.r,pop.working.g,pop.working.b][index]*255)
                            Layout.preferredWidth: 28; color: Night.color((typeof win !== "undefined" && win.night === true), "#6c2844", "ink")
                        }
                    }
                }
                TextField {
                    id: hex
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    objectName: "paletteHex"
                    Accessible.name: qsTr("Цвет HEX")
                    selectByMouse: true
                    Binding on text { when: !hex.activeFocus; value: pop.hexOf(pop.working) }
                    validator: RegularExpressionValidator { regularExpression: /#[0-9A-Fa-f]{6}/ }
                    onTextEdited: { if (acceptableInput) pop.working=text }
                    background: Rectangle { radius: 6; color: Night.color((typeof win !== "undefined" && win.night === true), "#fffaf6", "surface"); border.color: hex.activeFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#a0204e", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#dfb4b7", "edge") }
                }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#ddbab7", "surface") }
        Note { text: qsTr("ЗАКРЕПЛЁННЫЕ ЦВЕТА"); font.pixelSize: 10; font.bold: true; font.letterSpacing: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#733450", "ink") }
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: pop.pinned
                delegate: Button {
                    required property int index
                    required property string modelData
                    objectName: "paletteSlot"+index
                    implicitWidth: 28; implicitHeight: 29
                    hoverEnabled: true
                    Accessible.name: qsTr("Закреплённый цвет ")+(index+1)
                    onClicked: {pop.slot=index; pop.working=modelData; hex.focus=false}
                    background: Rectangle {
                        radius: 7; color: modelData
                        border.width: index===pop.slot || parent.visualFocus ? 3 : 1
                        border.color: index===pop.slot || parent.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#b73465", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#c798a3", "edge")
                    }
                    contentItem: Item {}
                }
            }
            Item { Layout.fillWidth: true }
            StudioButton {
                text: qsTr("Закрепить")
                objectName: "pinPalette"
                kind: StudioButton.Minor
                enabled: pop.slot>=0
                ToolTip.visible: hovered && enabled
                ToolTip.text: qsTr("Заменить выбранный закреплённый цвет новым")
                onClicked: pop.pinColor(pop.slot,pop.hexOf(pop.working))
            }
        }
        StudioButton {
            objectName: "paletteApply"
            Layout.fillWidth: true
            kind: StudioButton.Primary
            text: qsTr("Применить цвет")
            enabled: !hex.activeFocus || hex.acceptableInput
            onClicked: { pop.useColor(pop.hexOf(pop.working)); pop.close() }
        }
    }
}

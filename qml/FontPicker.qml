import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: picker
    objectName: "fontPicker"
    parent: Overlay.overlay
    modal: false
    dim: false
    focus: true
    padding: 5
    margins: 6
    width: 238
    height: choices.implicitHeight + 2*padding
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    property string activeFont: ""
    property Item origin
    property point anchor
    property bool showResult: false
    signal builtInChosen(bool useSerif)
    function place(at, span, available) {
        return Math.max(6, Math.min(available-span-6, at+span <= available-6 ? at : at-span))
    }
    x: place(anchor.x,width,parent.width)
    y: place(anchor.y,height,parent.height)
    function present(button,point) {
        origin = button
        anchor = button.mapToItem(parent,point.x,point.y)
        showResult = studioFonts.pending !== ""
        open()
    }
    function moveFocus(step) {
        for (let i=0; i<faces.count; ++i) {
            const row=faces.itemAt(i)
            if (step===0 ? row.selected : row.activeFocus) {
                faces.itemAt((i+step+faces.count)%faces.count).forceActiveFocus(Qt.PopupFocusReason)
                return
            }
        }
        if (faces.count) faces.itemAt(0).forceActiveFocus(Qt.PopupFocusReason)
    }
    onOpened: moveFocus(0)
    onAboutToHide: if (studioFonts.pending !== "") studioFonts.detachChoice()
    onClosed: if (origin && origin.visible && origin.enabled) origin.forceActiveFocus(Qt.PopupFocusReason)
    background: Rectangle {
        objectName: "fontSurface"
        color: "#fff9f1"
        radius: 8
        border.color: "#ca99a0"
    }
    contentItem: Column {
        id: choices
        spacing: 2
        Repeater {
            id: faces
            model: [{id:"builtin-sans", name:"Без засечек", style:"Системный", offline:true},
                    {id:"builtin-serif", name:"С засечками", style:"Системный", offline:true}].concat(studioFonts.catalog)
            delegate: Button {
                id: face
                required property var modelData
                objectName: "chooseFont-" + modelData.id
                width: choices.width
                height: 33
                padding: 0
                hoverEnabled: true
                enabled: studioFonts.pending === ""
                readonly property bool selected: picker.activeFont === modelData.id
                readonly property bool loading: studioFonts.pending === modelData.id
                text: modelData.name
                Accessible.name: text + (selected ? ", выбран" : "") + ", " + stateLabel.text
                Accessible.description: modelData.style
                Keys.onDownPressed: picker.moveFocus(1)
                Keys.onUpPressed: picker.moveFocus(-1)
                Keys.onReturnPressed: event => { if (!event.isAutoRepeat) clicked() }
                Keys.onEnterPressed: event => { if (!event.isAutoRepeat) clicked() }
                background: Rectangle {
                    radius: 5
                    color: face.down ? "#efbfca" : face.selected ? "#f8dfe2" : face.hovered ? "#f8ece7" : "transparent"
                    border.color: face.visualFocus ? "#a84a63" : "transparent"
                }
                contentItem: RowLayout {
                    spacing: 4
                    Note {
                        Layout.preferredWidth: 22
                        horizontalAlignment: Text.AlignRight
                        text: face.selected ? "✓" : ""
                        color: "#b61649"
                        font.bold: true
                    }
                    Note {
                        Layout.fillWidth: true
                        text: face.text
                        font.pixelSize: 13
                        font.bold: face.selected
                        color: face.selected ? "#761934" : "#402336"
                    }
                    Note {
                        id: stateLabel
                        Layout.rightMargin: 10
                        text: face.loading ? "Загрузка…" : face.modelData.offline ? "Офлайн" : "↓ Скачать"
                        font.pixelSize: 11
                        color: face.modelData.offline ? "#765961" : "#942448"
                    }
                }
                onClicked: {
                    if (modelData.id.startsWith("builtin-")) {
                        picker.builtInChosen(modelData.id === "builtin-serif")
                        picker.close()
                    } else {
                        picker.showResult = true
                        studioFonts.choose(modelData.id)
                    }
                }
            }
        }
        Note {
            width: choices.width
            visible: picker.showResult && studioFonts.pending==="" && text.length>0
            text: studioFonts.status
            wrapMode: Text.Wrap
            padding: 6
            font.pixelSize: 12
            color: wine
        }
    }
    Connections {
        target: studioFonts
        function onApplied() { picker.close() }
    }
}

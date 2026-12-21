import QtQuick
import QtQuick.Controls
import "NightPalette.js" as Night

FocusScope {
    id: panel
    objectName: "cardActions"
    required property var project
    required property var folderNames
    required property bool motion
    property bool editing: false
    property real placementOffsetY: 0
    property bool picking: false
    signal dismiss()
    signal commit(string field, var value)

    function focusFirst(keyboard) {
        rename.forceActiveFocus(keyboard ? Qt.TabFocusReason : Qt.OtherFocusReason)
    }
    function closePicker() {
        if (picker.visible) picker.close()
    }
    function editName() {
        nameEdit.text = project.name
        editing = true
        nameEdit.forceActiveFocus(Qt.TabFocusReason)
        nameEdit.selectAll()
    }
    function saveName() {
        if (save.enabled) commit("name", nameEdit.text.trim())
    }
    Keys.onEscapePressed: dismiss()

    component ActionIcon: AbstractButton {
        id: control
        required property url symbol
        required property int slot
        x: slot * width
        readonly property bool raised: pointer.hovered || visualFocus
        property real lift: raised ? 1 : 0
        Behavior on lift {
            enabled: panel.motion
            NumberAnimation { duration: 155; easing.type: Easing.OutCubic }
        }
        width: actions.width / 3
        height: actions.height
        padding: 0
        hoverEnabled: true
        activeFocusOnTab: true
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()
        background: Rectangle {
            radius: 6
            color: control.down ? Night.color((typeof win !== "undefined" && win.night === true), "#fbe5df", "surface") : "transparent"
            border.color: control.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#c57479", "edge") : "transparent"
        }
        // Only the artwork moves. The hit rectangle includes the caption at all times.
        contentItem: Item {
            Image {
                objectName: control.objectName + "Icon"
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.alignWhenCentered: false
                y: (parent.height-height)/2 - 9 * control.lift
                width: 23
                height: 23
                source: control.symbol
                sourceSize: Qt.size(46,46)
            }
            Note {
                objectName: control.objectName + "Label"
                width: parent.width
                height: 17
                y: parent.height - height - 2
                text: control.text
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: parent.width < 55 ? 10 : 12
                font.bold: true
                color: Night.color((typeof win !== "undefined" && win.night === true), "#a1234c", "ink")
                opacity: control.lift
            }
        }
        HoverHandler { id: pointer; cursorShape: Qt.PointingHandCursor; blocking: false }
    }
    Item {
        id: actions
        visible: !panel.editing
        x: 0
        y: 4
        height: parent.height - 8
        width: parent.width
        ActionIcon {
            id: rename
            objectName: "renameAction"
            slot: 0
            text: qsTr("Имя")
            Accessible.name: qsTr("Переименовать проект")
            symbol: ((typeof win !== "undefined" && win.night === true) ? "ActionPenNight.svg" : "ActionPen.svg")
            onClicked: panel.editName()
        }
        ActionIcon {
            id: moveButton
            objectName: "moveAction"
            slot: 1
            text: qsTr("Папка")
            Accessible.name: qsTr("Переместить в папку")
            symbol: ((typeof win !== "undefined" && win.night === true) ? "ActionFolderNight.svg" : "ActionFolder.svg")
            property var pointerPress: null
            PointHandler {
                acceptedButtons: Qt.LeftButton
                onActiveChanged: if (active) moveButton.pointerPress = point.scenePosition
            }
            onCanceled: pointerPress = null
            onClicked: {
                const pos = pointerPress
                pointerPress = null
                picker.showList(pos)
            }
        }
        ActionIcon {
            objectName: "statusButton"
            slot: 2
            text: panel.project.done ? qsTr("Вернуть") : qsTr("Готово")
            Accessible.name: panel.project.done ? qsTr("Вернуть в черновики") : qsTr("Завершить проект")
            symbol: panel.project.done ? ((typeof win !== "undefined" && win.night === true) ? "ActionUndoNight.svg" : "ActionUndo.svg") : ((typeof win !== "undefined" && win.night === true) ? "ActionDoneNight.svg" : "ActionDone.svg")
            onClicked: panel.commit("done", !panel.project.done)
        }
    }
    Repeater {
        model: 2
        Rectangle {
            required property int index
            objectName: "actionDivider" + index
            visible: actions.visible
            x: Math.round(actions.width * (index + 1) / 3 - .5)
            y: 21
            width: 1
            height: 22
            color: Night.color((typeof win !== "undefined" && win.night === true), "#d7b2ad", "surface")
        }
    }
    Item {
        visible: panel.editing
        anchors.fill: parent
        anchors.margins: 5
        TextField {
            id: nameEdit
            objectName: "renameInput"
            width: parent.width
            height: 28
            maximumLength: 70
            placeholderText: qsTr("Название проекта")
            Accessible.name: placeholderText
            selectByMouse: true
            leftPadding: 7
            rightPadding: 7
            color: Night.color((typeof win !== "undefined" && win.night === true), "#441c2c", "ink")
            font.pixelSize: 13
            background: Rectangle { radius: 4; color: Night.color((typeof win !== "undefined" && win.night === true), "#fffaf1", "surface"); border.color: Night.color((typeof win !== "undefined" && win.night === true), "#be516b", "edge") }
            onAccepted: panel.saveName()
            Keys.onEscapePressed: panel.dismiss()
        }
        Tag {
            objectName: "cancelAction"
            text: qsTr("Отмена")
            y: 31
            width: parent.width * .45 - 2
            height: 27
            onClicked: {
                panel.editing = false
                panel.focusFirst(visualFocus)
            }
        }
        Tag {
            id: save
            objectName: "saveAction"
            text: qsTr("Сохранить")
            y: 31
            x: parent.width * .45 + 2
            width: parent.width - x
            height: 27
            hot: true
            enabled: nameEdit.text.trim().length > 0 && nameEdit.text.trim() !== panel.project.name
            onClicked: panel.saveName()
        }
    }

    FolderPicker {
        id: picker
        trigger: moveButton
        placementOffsetY: panel.placementOffsetY
        folders: panel.folderNames
        currentFolder: panel.project.folder || ""
        onAboutToShow: panel.picking = true
        // An outside press can close the popup before the window sees the same press.
        onClosed: Qt.callLater(function() { if (!picker.visible) panel.picking = false })
        onChosen: value => panel.commit("folder", value)
    }
}

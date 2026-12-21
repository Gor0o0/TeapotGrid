import QtQuick
import QtQuick.Controls

ComboBox {
    id: picker
    property bool motion: true
    property string optionNamePrefix: "studioOption-"
    property string popupName: "studioComboMenu"
    hoverEnabled: true
    font.pixelSize: 13
    font.weight: Font.DemiBold
    implicitHeight: 34
    leftPadding: 11
    rightPadding: 36
    background: Rectangle {
        radius: 6
        color: picker.popup.visible || picker.down ? win.skin("#f1ced7", "surface")
             : picker.hovered ? win.skin("#fbe4e4", "surface") : win.skin("#fffbf5", "surface")
        border.color: picker.visualFocus || picker.popup.visible ? win.skin("#ad5671", "edge")
                                                                    : win.skin("#dfb4b1", "edge")
        border.width: picker.visualFocus ? 2 : 1
        opacity: picker.enabled ? 1 : .65
    }
    contentItem: Note {
        color: picker.enabled ? win.skin("#59253e", "ink") : win.skin("#8c6376", "ink")
        font: picker.font
        text: picker.displayText
        maximumLineCount: 1
    }
    indicator: Item {
        x: picker.width - 34
        y: 1
        width: 33
        height: picker.height - 2
        Rectangle {
            width: 1; height: parent.height * .57
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            color: win.skin("#ebc8c0", "edge")
        }
        Item {
            width: 12; height: 8
            anchors.centerIn: parent
            rotation: picker.popup.visible ? 180 : 0
            Behavior on rotation { enabled: picker.motion; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Rectangle {
                x: 1; y: 3; width: 6; height: 1.4; radius: .7; rotation: 40
                color: win.skin("#9d3e60", "ink")
            }
            Rectangle {
                x: 5; y: 3; width: 6; height: 1.4; radius: .7; rotation: -40
                color: win.skin("#9d3e60", "ink")
            }
        }
    }
    delegate: ItemDelegate {
        id: option
        required property int index
        objectName: picker.optionNamePrefix + (picker.valueRole ? picker.valueAt(index) : index)
        width: ListView.view ? ListView.view.width - (picker.count > 5 ? 7 : 0) : picker.width
        height: 34
        text: picker.textAt(index)
        font: picker.font
        hoverEnabled: true
        highlighted: picker.highlightedIndex === index
        readonly property bool chosen: picker.currentIndex === index
        contentItem: Note {
            text: option.text
            color: win.skin(option.chosen ? "#802643" : "#59253e", "ink")
            font: option.font
            leftPadding: 4
            rightPadding: 23
        }
        background: Rectangle {
            radius: 4
            color: option.highlighted || option.hovered ? win.skin("#f0ced8", "surface")
                   : option.chosen ? win.skin("#fff1eb", "surface") : "transparent"
            Rectangle {
                x: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 2; height: 16; radius: 1
                visible: option.chosen
                color: win.skin("#ad5172", "accent")
            }
        }
        Note {
            visible: option.chosen
            anchors.right: parent.right
            anchors.rightMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            text: "✓"
            color: win.skin("#963451", "ink")
        }
    }
    popup: Popup {
        id: menu
        objectName: picker.popupName
        y: picker.height + 4
        width: picker.width
        padding: 5
        margins: 10
        height: padding * 2 + Math.min(5, picker.count) * 34 + Math.max(0, Math.min(5, picker.count) - 1) * 2
        background: Rectangle {
            radius: 7
            color: win.skin("#fff8f1", "surface")
            border.color: win.skin("#ce8799", "edge")
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(44, parent.width * .32); height: 2
                radius: 1
                color: win.skin("#ad5172", "accent")
            }
        }
        contentItem: ListView {
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: menu.visible ? picker.delegateModel : null
            currentIndex: picker.highlightedIndex
            highlightMoveDuration: 0
            ScrollBar.vertical: ScrollBar { policy: picker.count > 5 ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
        }
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: picker.motion ? 130 : 0; easing.type: Easing.OutCubic }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: picker.motion ? 85 : 0; easing.type: Easing.InQuad }
        }
    }
}

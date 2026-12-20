import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: shelf
    objectName: "importShelf"
    signal dropped()
    readonly property var photos: importUi.rows
    readonly property int total: photos.length
    property int selected: 0
    property string lastKey: ""
    readonly property var current: photos[selected] || ({ key:"", name:"" })
    readonly property bool shortView: height < 180
    color: "#f5e9e4"
    border.color: drop.containsDrag ? "#ba1b48" : "#ecd5ce"
    border.width: drop.containsDrag ? 2 : 1
    radius: 9

    function reveal(i) {
        selected = Math.min(Math.max(0,i),Math.max(0,total-1))
        lastKey = current.key
        Qt.callLater(scrollToSelection)
    }
    function scrollToSelection() {
        if (total && order.count > selected)
            order.positionViewAtIndex(selected,GridView.Contain)
    }
    onPhotosChanged: {
        const found=photos.findIndex(p => p.key===lastKey)
        reveal(found<0 ? selected : found)
    }
    function shift(direction) {
        if (selected+direction>=0 && selected+direction<total)
            studio.reorder(selected,selected+direction)
    }

    Column {
        visible: !shelf.total
        anchors.centerIn: parent
        spacing: 7
        Image {
            visible: shelf.height>140
            anchors.horizontalCenter: parent.horizontalCenter
            source: "stack.svg"
            sourceSize: Qt.size(44,44)
            opacity: .8
        }
        Note {
            anchors.horizontalCenter: parent.horizontalCenter
            text: studio.post ? "В посте нет фотографий" : "Перетащите изображения сюда"
            font.family: win.serif
            font.pixelSize: 18
            font.bold: true
            color: win.wine
        }
        Note {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "PNG   ·   JPEG   ·   WebP"
            font.pixelSize: 12
            color: "#835866"
        }
    }
    Rectangle {
        id: preview
        visible: shelf.total>0
        width: shelf.shortView ? 166 : Math.min(246,Math.round(parent.width*.28))
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.margins: 8
        color: "#352633"
        radius: 6
        Image {
            id: large
            objectName: "queuePreview"
            anchors.fill: parent
            anchors.margins: 7
            anchors.bottomMargin: shelf.shortView ? 7 : 30
            asynchronous: true
            sourceSize: Qt.size(400,400)
            source: shelf.current.key ? "image://queue/"+shelf.current.key : ""
            cache: false
            fillMode: Image.PreserveAspectFit
        }
        Note {
            visible: large.status===Image.Error
            text: "Нет превью"
            color: "#fff4e4"
            anchors.centerIn: parent
        }
        Note {
            visible: !shelf.shortView
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width-20
            height: 29
            horizontalAlignment: Text.AlignHCenter
            text: shelf.current.name
            elide: Text.ElideMiddle
            color: "#ffebea"
            font.pixelSize: 12
        }
    }

    RowLayout {
        id: tools
        visible: shelf.total>0
        anchors.top: parent.top
        anchors.left: preview.right
        anchors.right: parent.right
        anchors.leftMargin: 14
        anchors.rightMargin: 12
        anchors.topMargin: 6
        height: 29
        spacing: 5
        Note {
            text: "Кадр "+(shelf.selected+1)+" из "+shelf.total
            objectName: "queueCount"
            color: win.wine
            font.bold: true
            font.pixelSize: 14
        }
        Note {
            Layout.fillWidth: true
            leftPadding: 6
            font.pixelSize: 12
            text: shelf.shortView ? shelf.current.name : "·   Порядок слайдов"
            elide: Text.ElideMiddle
            color: "#885664"
        }
        Tag {
            objectName: "queueBack"
            Layout.preferredHeight: 27
            enabled: shelf.selected>0
            text: "‹  Левее"
            onClicked: shelf.shift(-1)
        }
        Tag {
            objectName: "queueForward"
            Layout.preferredHeight: 27
            enabled: shelf.selected+1<shelf.total
            text: "Правее  ›"
            onClicked: shelf.shift(1)
        }
    }
    GridView {
        id: order
        objectName: "importGrid"
        visible: shelf.total>0
        clip: true
        anchors.left: preview.right
        anchors.leftMargin: 10
        anchors.top: tools.bottom
        anchors.topMargin: 4
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 6
        readonly property int columns: Math.max(1,Math.floor((width-12)/97))
        cellWidth: Math.floor((width-12)/columns)
        cellHeight: Math.max(58,Math.min(101,Math.floor(height/Math.max(1,Math.round(height/96)))))
        model: shelf.photos
        cacheBuffer: cellHeight
        boundsBehavior: Flickable.StopAtBounds
        activeFocusOnTab: true
        keyNavigationEnabled: false
        onWidthChanged: Qt.callLater(shelf.scrollToSelection)
        onHeightChanged: Qt.callLater(shelf.scrollToSelection)
        Keys.onLeftPressed: shelf.reveal(shelf.selected-1)
        Keys.onRightPressed: shelf.reveal(shelf.selected+1)
        Keys.onUpPressed: shelf.reveal(shelf.selected-columns)
        Keys.onDownPressed: shelf.reveal(shelf.selected+columns)
        Keys.onPressed: event => {
            if (event.key===Qt.Key_Home) shelf.reveal(0)
            else if (event.key===Qt.Key_End) shelf.reveal(shelf.total-1)
            else if (event.key===Qt.Key_Delete && shelf.total) studio.reorder(shelf.selected,-1)
            else return
            event.accepted=true
        }
        ScrollBar.vertical: ScrollBar {
            policy: order.contentHeight>order.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
        }
        delegate: Item {
            required property int index
            required property var modelData
            id: tile
            objectName: "queued"+index
            readonly property bool chosen: index===shelf.selected
            width: order.cellWidth
            height: order.cellHeight
            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                radius: 6
                color: "#fffbf5"
                border.color: tile.chosen ? win.berry : tileHit.containsMouse ? "#c38491" : "#decaca"
                border.width: tile.chosen ? 2 : 1
                Image {
                    id: miniature
                    objectName: "queueThumb"+tile.index
                    anchors.fill: parent
                    anchors.margins: 5
                    fillMode: Image.PreserveAspectCrop
                    clip: true
                    asynchronous: true
                    sourceSize: Qt.size(176,176)
                    source: "image://queue/"+tile.modelData.key
                    cache: false
                }
                Note {
                    visible: miniature.status===Image.Error
                    anchors.centerIn: parent
                    text: "Ошибка"
                    font.pixelSize: 11
                    color: win.wine
                }
                MouseArea {
                    id: tileHit
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: { shelf.reveal(tile.index); order.forceActiveFocus(Qt.MouseFocusReason) }
                    ToolTip.visible: containsMouse
                    ToolTip.delay: 650
                    ToolTip.text: tile.modelData.name
                }
                Rectangle {
                    x: 5; y: 5; width: Math.max(25,n.implicitWidth+10); height: 20
                    color: tile.chosen ? win.berry : "#df352633"
                    radius: 3
                    Note {
                        id: n; anchors.centerIn: parent
                        color: "#fff8ee"
                        font.pixelSize: 11; font.bold: true
                        text: String(tile.index+1).padStart(2,"0")
                    }
                }
                Button {
                    id: remove
                    objectName: "discardQueued"+tile.index
                    Accessible.name: "Убрать фото "+(tile.index+1)
                    anchors.top: parent.top; anchors.right: parent.right
                    width: 30; height: 30
                    focusPolicy: Qt.ClickFocus
                    background: Rectangle {
                        anchors.centerIn: parent
                        width: 20; height: 20; radius: 10
                        color: remove.hovered ? win.berry : "#eefff9f0"
                    }
                    contentItem: Text {
                        text: "×"
                        font.pixelSize: 15
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        color: remove.hovered ? "white" : win.wine
                    }
                    onClicked: studio.reorder(tile.index,-1)
                }
            }
        }
    }
    MouseArea {
        anchors.fill: order
        enabled: order.visible
        acceptedButtons: Qt.NoButton
        onWheel: event => {
            const dy=event.pixelDelta.y || event.angleDelta.y*order.cellHeight/120
            const limit=order.originY+Math.max(0,order.contentHeight-order.height)
            order.cancelFlick()
            order.contentY=Math.max(order.originY,Math.min(limit,order.contentY-dy))
            event.accepted=true
        }
    }
    DropArea {
        id: drop
        anchors.fill: parent
        objectName: "drop"
        onDropped: dropEvent => {
            if(dropEvent.hasUrls){
                shelf.dropped()
                studio.files(dropEvent.urls)
                dropEvent.acceptProposedAction()
            }
        }
    }
}

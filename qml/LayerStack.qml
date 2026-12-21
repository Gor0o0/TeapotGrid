import QtQuick
import QtQuick.Controls
import "NightPalette.js" as Night

Rectangle {
    id: stack
    required property var layers
    required property int selected
    required property var marked
    property bool tight: false
    readonly property int rowHeight: tight ? 27 : 32
    property int maxRows: tight ? 2 : 3
    property string rowPrefix: ""
    property bool keepScrollChannel: true
    readonly property bool dragging: fromRow >= 0
    property int fromRow: -1
    property int toRow: -1
    property real pointerY: 0
    signal choose(int index, bool extend)
    signal eye(int index)
    signal context(int index, Item item, point at)
    signal rearrange(int from, int to)

    color: Night.color((typeof win !== "undefined" && win.night === true), "#fffaf5", "surface")
    border.color: Night.color((typeof win !== "undefined" && win.night === true), "#e5c4c6", "edge")
    radius: 7
    implicitHeight: maxRows*rowHeight+8

    function visualIndex(backendIndex) { return layers.length - 1 - backendIndex }
    function backendIndex(visual) { return layers.length - 1 - visual }
    function showSelected() {
        if (visible && !dragging && selected>=0 && selected<layers.length)
            rail.positionViewAtIndex(visualIndex(selected), ListView.Contain)
    }
    onSelectedChanged: Qt.callLater(showSelected)
    function updatePointer(y) {
        pointerY=y
        toRow=Math.min(layers.length-1,Math.max(0,Math.floor((rail.contentY+y)/rowHeight)))
    }
    function stop(commit) {
        const from=fromRow, to=toRow
        fromRow=-1; toRow=-1
        if (commit && from>=0 && to>=0 && from!==to) {
            rearrange(backendIndex(from),backendIndex(to))
        }
    }
    Keys.onEscapePressed: e => {
        e.accepted=dragging
        if (dragging) stop(false)
    }
    onVisibleChanged: {
        if (!visible && dragging) stop(false)
        else Qt.callLater(showSelected)
    }
    Timer {
        interval: 35; running: stack.dragging; repeat: true
        onTriggered: {
            const up = stack.pointerY < 13, down = stack.pointerY > rail.height-13
            if (up || down) {
                rail.contentY=Math.max(0,Math.min(rail.contentHeight-rail.height,rail.contentY+(up ? -8 : 8)))
                stack.updatePointer(stack.pointerY)
            }
        }
    }
    ListView {
        id: rail
        objectName: stack.rowPrefix+"layerRows"
        anchors.fill: parent; anchors.margins: 4
        clip: true
        model: stack.layers.length
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: stack.dragging ? Math.min(contentHeight, 3000) : 220
        interactive: !stack.dragging
        WheelHandler {
            // Keep the inspector still, including when the list is at either end.
            target: null
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: e => {
                if (!stack.dragging) {
                    const step = e.pixelDelta.y || e.angleDelta.y / 120 * stack.rowHeight * 2
                    rail.contentY = Math.max(0, Math.min(Math.max(0,rail.contentHeight-rail.height),rail.contentY-step))
                }
                e.accepted = true
            }
        }
        ScrollBar.vertical: ScrollBar {
            policy: rail.contentHeight>rail.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
            width: 7
        }
        delegate: Item {
            id: row
            required property int index
            readonly property int layerIndex: stack.backendIndex(index)
            readonly property var record: stack.layers[layerIndex] || ({})
            readonly property bool picked: stack.selected===layerIndex
            readonly property bool grouped: stack.marked.includes(layerIndex)
            readonly property string title: (String(record.text||"").trim().split("\n")[0] || qsTr("Пустой слой"))
            width: rail.width-(stack.keepScrollChannel || rail.contentHeight>rail.height ? 8 : 0)
            height: stack.rowHeight
            Rectangle {
                anchors.fill: parent; anchors.bottomMargin: 2; radius: 4
                color: row.picked ? Night.color((typeof win !== "undefined" && win.night === true), "#f5dce2", "surface") : row.grouped ? Night.color((typeof win !== "undefined" && win.night === true), "#fae9e9", "surface") :
                       label.hovered || labelMouse.containsMouse ? Night.color((typeof win !== "undefined" && win.night === true), "#fbefea", "surface") : "transparent"
                opacity: stack.fromRow===row.index ? .55 : 1
                border.color: label.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#b04967", "edge") : "transparent"
            }
            Rectangle {
                visible: row.grouped
                x: 1; width: 2; height: parent.height-9; y: 3
                radius: 1; color: row.picked ? Night.color((typeof win !== "undefined" && win.night === true), "#a01a48", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#c07a90", "surface")
            }
            Item {
                id: handle
                objectName: stack.rowPrefix+"layerGrip"+row.layerIndex
                width: stack.tight ? 17 : 22; height: parent.height; x: 4
                opacity: stack.layers.length>1 ? 1 : .27
                Grid {
                    anchors.centerIn: parent; columns: 2; spacing: 2
                    Repeater { model: 6; Rectangle { width: 2; height: 2; radius: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#855267", "surface") } }
                }
                MouseArea {
                    id: gripEvent
                    anchors.fill: parent
                    enabled: stack.layers.length>1
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real startY
                    onPressed: m => { startY=mapToItem(rail,m.x,m.y).y; label.forceActiveFocus(Qt.MouseFocusReason) }
                    onPositionChanged: m => {
                        if (!pressed) return
                        const y=mapToItem(rail,m.x,m.y).y
                        if (!stack.dragging && Math.abs(y-startY)>=4) {
                            stack.fromRow=row.index
                        }
                        if (stack.dragging) stack.updatePointer(y)
                    }
                    onReleased: m => {
                        if (stack.dragging) {
                            stack.updatePointer(mapToItem(rail,m.x,m.y).y)
                            stack.stop(mapToItem(rail,m.x,m.y).x >= -30 && mapToItem(rail,m.x,m.y).x <= rail.width+30)
                        }
                    }
                    onCanceled: stack.stop(false)
                    ToolTip.visible: containsMouse && !pressed
                    ToolTip.delay: 600; ToolTip.text: qsTr("Потяните, чтобы поменять порядок")
                }
            }
            ItemDelegate {
                id: label
                x: handle.x+handle.width
                objectName: stack.rowPrefix+"layerRow"+row.layerIndex
                activeFocusOnTab: true
                focusPolicy: Qt.StrongFocus
                width: Math.max(0,eyeButton.x-x)
                height: row.height-2
                text: row.title
                Accessible.name: row.title+(row.record.hidden ? qsTr(", скрыт") : "")
                padding: 1
                background: Item {}
                contentItem: Text {
                    text: row.title; textFormat: Text.PlainText
                    font.pixelSize: stack.tight ? 11 : 12
                    font.weight: row.picked ? Font.DemiBold : Font.Normal
                    color: row.record.hidden ? Night.color((typeof win !== "undefined" && win.night === true), "#866e78", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#472337", "ink")
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                onClicked: stack.choose(row.layerIndex,false)
                Keys.onPressed: e => {
                    if (e.key===Qt.Key_Escape && stack.dragging) { stack.stop(false); e.accepted=true; return }
                    if (e.key!==Qt.Key_Up && e.key!==Qt.Key_Down) return
                    const next=row.index+(e.key===Qt.Key_Up ? -1 : 1)
                    if (next>=0 && next<stack.layers.length) {
                        if (e.modifiers & Qt.AltModifier) stack.rearrange(row.layerIndex,stack.backendIndex(next))
                        else stack.choose(stack.backendIndex(next), !!(e.modifiers & Qt.ShiftModifier))
                        Qt.callLater(function() {
                            rail.positionViewAtIndex(next,ListView.Contain)
                            const dest=rail.itemAtIndex(next)
                            if (dest) dest.focusLabel()
                        })
                    }
                    e.accepted=true
                }
                MouseArea {
                    id: labelMouse
                    anchors.fill: parent; hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: m => {
                        label.forceActiveFocus(Qt.MouseFocusReason)
                        if (m.button===Qt.RightButton) stack.context(row.layerIndex,label,Qt.point(m.x,m.y))
                        else stack.choose(row.layerIndex, !!(m.modifiers & Qt.ShiftModifier))
                    }
                }
                ToolTip.visible: labelMouse.containsMouse && row.title.length > (stack.tight ? 11 : 26)
                ToolTip.delay: 600; ToolTip.text: row.title
            }
            function focusLabel() { label.forceActiveFocus(Qt.TabFocusReason) }
            Button {
                id: eyeButton
                objectName: stack.rowPrefix+"layerEye"+row.layerIndex
                x: rowMenu.x - width
                width: stack.tight ? 23 : 29; height: row.height-2
                padding: 0; hoverEnabled: true
                Accessible.name: (row.record.hidden ? qsTr("Показать: ") : qsTr("Скрыть: "))+row.title
                onClicked: stack.eye(row.layerIndex)
                background: Rectangle {
                    anchors.margins: 2; radius: 4
                    color: eyeButton.down || eyeButton.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#ebcbd4", "surface") : "transparent"
                    border.color: eyeButton.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#a53b5d", "edge") : "transparent"
                }
                contentItem: Image {
                    source: row.record.hidden ? ((typeof win !== "undefined" && win.night === true) ? "layer-eye-offNight.svg" : "layer-eye-off.svg") : ((typeof win !== "undefined" && win.night === true) ? "layer-eyeNight.svg" : "layer-eye.svg")
                    fillMode: Image.Pad; sourceSize.width: 15; sourceSize.height: 15
                    opacity: row.record.hidden ? .63 : .91
                }
                ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
            }
            StudioButton {
                id: rowMenu
                objectName: stack.rowPrefix+"layerMenu"+row.layerIndex
                kind: StudioButton.Minor
                x: row.width-width-2
                width: stack.tight ? 20 : 24; height: row.height-2
                text: "⋯"
                Accessible.name: qsTr("Действия слоя: ") + row.title
                ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                HoverHandler { id: rowMenuPointer }
                onClicked: stack.context(row.layerIndex, rowMenu, rowMenuPointer.hovered
                                         ? rowMenuPointer.point.position : Qt.point(width/2,height/2))
                background: Rectangle {
                    anchors.margins: 2; radius: 4
                    color: rowMenu.hovered || rowMenu.down ? win.skin("#ebcbd4", "surface") : "transparent"
                    border.width: rowMenu.visualFocus ? 1 : 0
                    border.color: win.skin("#a53b5d", "edge")
                }
            }
        }
    }
    Rectangle {
        objectName: stack.rowPrefix+"layerDropMarker"
        z: 5
        visible: stack.dragging && stack.toRow!==stack.fromRow
        x: rail.x+2; width: rail.width-10; height: 2; radius: 1
        y: rail.y+Math.max(0,Math.min(rail.height-2,
           (stack.toRow+(stack.toRow>stack.fromRow ? 1 : 0))*stack.rowHeight-rail.contentY-1))
        color: Night.color((typeof win !== "undefined" && win.night === true), "#b32050", "surface")
    }
}

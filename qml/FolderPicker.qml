import QtQuick
import QtQuick.Controls
import "NightPalette.js" as Night

Popup {
    id: picker
    required property Item trigger
    required property var folders
    required property string currentFolder
    property real placementOffsetY: 0
    signal chosen(string value)
    readonly property var matching: [""].concat(folders).filter(
        value => title(value).toLowerCase().includes(search.text.trim().toLowerCase()))
    property real anchorX: 0
    property real anchorTop: 0
    property real anchorBottom: 0
    readonly property int buttonGap: 5
    readonly property int maxRows: 5
    readonly property int rowHeight: 32
    readonly property int listTop: 76
    readonly property bool overflows: matching.length * rowHeight > list.height + .5
    property bool pointerAnchored: false
    property bool above: false
    function title(value) { return value || qsTr("Без папки") }
    function showList(scenePress) {
        search.text = ""
        pointerAnchored = scenePress !== null && scenePress !== undefined
        if (pointerAnchored) {
            const pos = parent.mapFromItem(null, scenePress.x, scenePress.y)
            anchorX = pos.x
            anchorTop = pos.y
            anchorBottom = pos.y
        } else {
            const top = trigger.mapToItem(parent, trigger.width / 2, 0)
            const bottom = trigger.mapToItem(parent, trigger.width / 2, trigger.height)
            anchorX = top.x
            anchorTop = top.y + placementOffsetY
            anchorBottom = bottom.y + placementOffsetY
        }
        const gap = pointerAnchored ? 0 : buttonGap
        const spaceBelow = parent.height - 10 - anchorBottom - gap
        const spaceAbove = anchorTop - 10 - gap
        above = height > spaceBelow && spaceAbove > spaceBelow
        open()
        list.currentIndex = Math.max(0, matching.indexOf(currentFolder))
        list.positionViewAtIndex(list.currentIndex, ListView.Contain)
        search.forceActiveFocus(Qt.PopupFocusReason)
    }
    function choose(index) {
        if (index < 0 || index >= matching.length) return
        const value = matching[index]
        close()
        if (value !== currentFolder) chosen(value)
    }
    parent: Overlay.overlay
    padding: 9
    width: Math.min(246, parent.width - 20)
    height: Math.min(parent.height - 20, 2 * padding + listTop + rowHeight * Math.max(1, Math.min(maxRows, matching.length)))
    x: Math.round(Math.max(10, Math.min(pointerAnchored ? anchorX : anchorX - width / 2, parent.width - width - 10)))
    y: Math.round(Math.max(10, Math.min(above ? anchorTop - height - (pointerAnchored ? 0 : buttonGap) : anchorBottom + (pointerAnchored ? 0 : buttonGap), parent.height - height - 10)))
    focus: true
    modal: false
    dim: false
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    onClosed: if (trigger.visible && trigger.enabled) trigger.forceActiveFocus(Qt.OtherFocusReason)
    background: Item {
        objectName: "folderBounds"
        Canvas {
            id: paper
            objectName: "folderPaperPattern"
            anchors.fill: parent
            readonly property url motif: Qt.resolvedUrl("PickerDamask.svg")
            property bool patternReady: false
            // Leave three opaque pixels before the closest control on each side.
            readonly property real sideFade: Math.max(0, Math.min(6, picker.padding - 3, width * .12))
            Component.onCompleted: {
                loadImage(motif)
                patternReady = isImageLoaded(motif)
                requestPaint()
            }
            onImageLoaded: {
                patternReady = isImageLoaded(motif)
                requestPaint()
            }
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onSideFadeChanged: requestPaint()
            onPaint: {
                if (width <= 0 || height <= 0) return
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.save()
                const plum = ctx.createLinearGradient(0, 0, 0, height)
                plum.addColorStop(0, "#502d4b")
                plum.addColorStop(.57, "#42233e")
                plum.addColorStop(1, "#321b32")
                ctx.fillStyle = plum
                ctx.fillRect(0, 0, width, height)
                if (patternReady) {
                    ctx.globalAlpha = .63
                    for (let y = 0; y < height; y += 96)
                        for (let x = 0; x < width; x += 100)
                            ctx.drawImage(motif, x, y, 100, 96)
                    ctx.globalAlpha = 1
                }
                ctx.fillStyle = "#db969c"
                ctx.fillRect(0, 0, width, 3)
                ctx.fillRect(0, height - 3, width, 3)
                const fade = ctx.createLinearGradient(0, 0, width, 0)
                const t = sideFade / width
                fade.addColorStop(0, "transparent")
                fade.addColorStop(.46 * t, "rgba(255,255,255,0.51)")
                fade.addColorStop(t, "white")
                fade.addColorStop(1 - t, "white")
                fade.addColorStop(1 - .46 * t, "rgba(255,255,255,0.51)")
                fade.addColorStop(1, "transparent")
                ctx.globalCompositeOperation = "destination-in"
                ctx.fillStyle = fade
                ctx.fillRect(0, 0, width, height)
                ctx.restore()
            }
        }
        // Keep the decorative extents inspectable without adding any hit areas.
        Item { objectName: "folderTopRule"; anchors.top: parent.top; width: parent.width; height: 3 }
        Item { objectName: "folderBottomRule"; anchors.bottom: parent.bottom; width: parent.width; height: 3 }
    }
    contentItem: Item {
        Note {
            x: 3
            width: parent.width - 6
            height: 22
            text: qsTr("Переместить в папку")
            font.bold: true
            font.pixelSize: 14
            color: Night.color((typeof win !== "undefined" && win.night === true), "#fff2e4", "ink")
        }
        TextField {
            id: search
            objectName: "folderSearch"
            y: 27
            width: parent.width
            height: 35
            font.pixelSize: 13
            color: Night.color((typeof win !== "undefined" && win.night === true), "#fff0e8", "ink")
            selectByMouse: true
            leftPadding: 34
            rightPadding: 11
            selectionColor: Night.color((typeof win !== "undefined" && win.night === true), "#ab3a5b", "accent")
            selectedTextColor: Night.color((typeof win !== "undefined" && win.night === true), "#fff8ef", "ink")
            placeholderText: qsTr("Поиск по названию")
            placeholderTextColor: Night.color((typeof win !== "undefined" && win.night === true), "#e1b9ca", "ink")
            Accessible.name: placeholderText
            background: Rectangle {
                color: search.activeFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#654059", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#57364f", "surface")
                border.color: search.activeFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#e4abae", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#9c718d", "edge")
                radius: 8
            }
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
            Keys.onEscapePressed: picker.close()
            onAccepted: picker.choose(list.currentIndex)
        }
        Image {
            objectName: "folderSearchGlyph"
            x: 10
            y: search.y + (search.height - height) / 2
            width: 15
            height: 15
            source: "FolderSearchIvory.svg"
            sourceSize: Qt.size(30, 30)
        }
        Rectangle {
            objectName: "folderSearchDivider"
            x: 1
            y: search.y + search.height + 7
            width: parent.width - 2
            height: 1
            color: Night.color((typeof win !== "undefined" && win.night === true), "#ad7b96", "surface")
        }
        ListView {
            id: list
            objectName: "folderResults"
            clip: true
            y: picker.listTop
            width: parent.width
            height: parent.height - y
            boundsBehavior: Flickable.StopAtBounds
            model: picker.matching
            onModelChanged: {
                currentIndex = count > 0 ? 0 : -1
                positionViewAtBeginning()
            }
            ScrollBar.vertical: ScrollBar {
                objectName: "pickerScroll"
                policy: picker.overflows ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                width: 9
                padding: 2
                minimumSize: .14
                contentItem: Rectangle {
                    implicitWidth: 4
                    radius: 2
                    color: parent.pressed ? Night.color((typeof win !== "undefined" && win.night === true), "#f2ccd4", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#c08ba6", "surface")
                }
                background: Rectangle {
                    radius: 3
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#5c3854", "surface")
                }
            }
            delegate: AbstractButton {
                id: row
                required property string modelData
                required property int index
                objectName: "folderResult" + index
                width: list.width - (picker.overflows ? 11 : 0)
                height: picker.rowHeight
                text: picker.title(modelData)
                readonly property bool current: modelData === picker.currentFolder
                Accessible.name: text + (current ? qsTr(", текущая папка") : "")
                hoverEnabled: true
                Keys.onReturnPressed: picker.choose(index)
                onClicked: picker.choose(index)
                background: Rectangle {
                    radius: 5
                    color: row.hovered || row.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#7a4866", "surface") :
                           row.ListView.isCurrentItem ? Night.color((typeof win !== "undefined" && win.night === true), "#66405d", "surface") : "transparent"
                }
                contentItem: Item {
                    Rectangle {
                        objectName: "folderRowLine" + row.index
                        visible: row.index + 1 < list.count
                        x: 7
                        y: parent.height - 1
                        width: parent.width - 14
                        height: 1
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#4ec698b3", "surface")
                    }
                    Image {
                        x: 8
                        y: 8
                        width: 16
                        height: 16
                        source: "PickerFolderIvory.svg"
                        sourceSize: Qt.size(32,32)
                    }
                    Note {
                        x: 32
                        width: parent.width - 58
                        height: parent.height
                        text: row.text
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#fff0e8", "ink")
                        font.bold: row.current
                        font.pixelSize: 13
                    }
                    Note {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        height: parent.height
                        visible: row.current
                        text: "✓"
                        font.bold: true
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#f7bfc6", "ink")
                    }
                }
            }
        }
        Note {
            objectName: "noFoldersFound"
            visible: !list.count
            y: list.y
            height: 32
            width: parent.width
            text: qsTr("Папки не найдены")
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 13
            color: Night.color((typeof win !== "undefined" && win.night === true), "#ecc8d4", "ink")
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "NightPalette.js" as Night

Popup {
    id: picker
    objectName: "fontPicker"
    parent: Overlay.overlay
    modal: false
    dim: false
    focus: true
    padding: 5
    margins: 6
    width: Math.min(328, parent ? parent.width - 22 : 328)
    height: choices.implicitHeight + 2*padding
    closePolicy: filterPanel.visible ? Popup.NoAutoClose : Popup.CloseOnEscape | Popup.CloseOnPressOutside
    property string activeFont: ""
    property Item origin
    property point anchor
    property bool showResult: false
    property bool motion: true
    property bool onlyCyrillic: false
    property bool onlyOffline: false
    property string category: ""
    readonly property int filterCount: Number(onlyCyrillic) + Number(onlyOffline) + Number(category !== "")
    function resetFilters() {
        onlyCyrillic = false
        onlyOffline = false
        category = ""
    }
    readonly property var catalog: [
        {id:"builtin-sans", name:qsTr("Без засечек"), style:qsTr("Системный"), offline:true, cyrillic:true, category:"sans"},
        {id:"builtin-serif", name:qsTr("С засечками"), style:qsTr("Системный"), offline:true, cyrillic:true, category:"serif"}
    ].concat(studioFonts.catalog)
    readonly property var matches: catalog.filter(font => {
        if (onlyCyrillic && !font.cyrillic) return false
        if (onlyOffline && !font.offline) return false
        if (category && category !== font.category) return false
        const query = fontSearch ? fontSearch.text.trim().toLocaleLowerCase() : ""
        return !query || font.name.toLocaleLowerCase().includes(query)
    })
    onMatchesChanged: if (list) list.contentY = 0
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
        fontSearch.clear()
        open()
    }
    function focusRow(index) {
        const row = faces.itemAt(index)
        if (!row) return
        if (row.y < list.contentY) list.contentY = row.y
        if (row.y + row.height > list.contentY + list.height)
            list.contentY = row.y + row.height - list.height
        row.forceActiveFocus(Qt.PopupFocusReason)
    }
    function moveFocus(step) {
        if (!faces.count || studioFonts.pending !== "") return
        for (let i = 0; i < faces.count; ++i) {
            const row = faces.itemAt(i)
            if (row && row.activeFocus) {
                if (i === 0 && step < 0) fontSearch.forceActiveFocus()
                else focusRow((i + step + faces.count) % faces.count)
                return
            }
        }
        focusRow(step < 0 ? faces.count - 1 : 0)
    }
    onOpened: fontSearch.forceActiveFocus(Qt.PopupFocusReason)
    onAboutToHide: {
        filterPanel.close()
        if (studioFonts.pending !== "") studioFonts.detachChoice()
    }
    onClosed: if (origin && origin.visible && origin.enabled) origin.forceActiveFocus(Qt.PopupFocusReason)
    background: Item { objectName: "fontSurface" }
    contentItem: Column {
        id: choices
        spacing: 8
        RowLayout {
            width: choices.width
            spacing: 8
            TextField {
                id: fontSearch
                objectName: "fontSearch"
                Layout.fillWidth: true; Layout.preferredHeight: 34
                leftPadding: 8
                placeholderText: qsTr("Найти шрифт…")
                Accessible.name: placeholderText
                color: win.skin("#492437", "ink")
                background: Rectangle {
                    radius: 5; color: win.skin("#fffaf6", "surface")
                    border.color: fontSearch.activeFocus ? win.skin("#b94969", "edge") : win.skin("#dfc4be", "edge")
                }
                Keys.onDownPressed: picker.moveFocus(1)
                Keys.onUpPressed: picker.moveFocus(-1)
            }
            StudioButton {
                id: filterButton
                objectName: "fontFilterButton"
                Layout.preferredHeight: 34
                Layout.preferredWidth: Math.max(87, Math.min(115, picker.width * .29))
                text: picker.filterCount ? qsTr("Фильтр · %1").arg(picker.filterCount) : qsTr("Фильтр")
                selected: filterPanel.visible || picker.filterCount > 0
                onClicked: filterPanel.visible ? filterPanel.close() : filterPanel.open()
            }
        }
        Rectangle {
            id: listSurface
            objectName: "fontListSurface"
            width: choices.width
            height: menuContents.implicitHeight + 10
            radius: 7
            color: win.skin("#fff9f1", "surface")
            border.color: win.skin("#ca99a0", "edge")
            Column {
                id: menuContents
                x: 5; y: 5; width: parent.width - 10
                spacing: 2
                Note {
                    width: menuContents.width
                    visible: !picker.matches.length
                    text: qsTr("Шрифты не найдены")
                    padding: 8
                }
                Flickable {
                    id: list
                    objectName: "fontCatalogList"
                    width: menuContents.width
                    height: Math.min(rows.implicitHeight, 7*35-2, Math.max(100, (picker.parent ? picker.parent.height : win.height) - 185))
                    visible: picker.matches.length > 0
                    contentHeight: rows.implicitHeight
                    contentWidth: width
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.VerticalFlick
                    ScrollBar.vertical: ScrollBar {
                        policy: rows.implicitHeight > list.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                    }
                    Column {
                        id: rows
                        width: list.width - (list.contentHeight > list.height ? 8 : 0)
                        spacing: 2
                        Repeater {
                            id: faces
                            model: picker.matches
                            delegate: Button {
                                id: face
                                required property var modelData
                                objectName: "chooseFont-" + modelData.id
                                width: rows.width
                                height: 33
                                padding: 0
                                hoverEnabled: true
                                enabled: studioFonts.pending === ""
                                readonly property bool selected: picker.activeFont === modelData.id
                                readonly property bool loading: studioFonts.pending === modelData.id
                                text: modelData.name
                                Accessible.name: text + (selected ? qsTr(", выбран") : "") + ", " + stateLabel.text
                                Accessible.description: modelData.style
                                ToolTip.visible: hovered && !!modelData.style
                                ToolTip.delay: 480
                                ToolTip.text: modelData.style
                                Keys.onDownPressed: picker.moveFocus(1)
                                Keys.onUpPressed: picker.moveFocus(-1)
                                Keys.onReturnPressed: event => { if (!event.isAutoRepeat) clicked() }
                                Keys.onEnterPressed: event => { if (!event.isAutoRepeat) clicked() }
                                background: Rectangle {
                                    radius: 5
                                    color: face.down ? Night.color((typeof win !== "undefined" && win.night === true), "#efbfca", "surface") : face.selected ? Night.color((typeof win !== "undefined" && win.night === true), "#f8dfe2", "surface") : face.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#f8ece7", "surface") : "transparent"
                                    border.color: face.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#a84a63", "edge") : "transparent"
                                }
                                contentItem: RowLayout {
                                    spacing: 4
                                    Note {
                                        Layout.preferredWidth: 22
                                        horizontalAlignment: Text.AlignRight
                                        text: face.selected ? "✓" : ""
                                        color: Night.color((typeof win !== "undefined" && win.night === true), "#b61649", "ink")
                                        font.bold: true
                                    }
                                    Note {
                                        Layout.fillWidth: true
                                        text: face.text
                                        font.pixelSize: 13
                                        font.bold: face.selected
                                        color: face.selected ? Night.color((typeof win !== "undefined" && win.night === true), "#761934", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#402336", "ink")
                                    }
                                    Note {
                                        id: stateLabel
                                        Layout.rightMargin: 10
                                        text: face.loading ? qsTr("Загрузка…") : face.modelData.offline ? qsTr("Офлайн") : qsTr("↓ Скачать")
                                        font.pixelSize: 11
                                        color: face.modelData.offline ? Night.color((typeof win !== "undefined" && win.night === true), "#765961", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#942448", "ink")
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
                    }
                }
                Note {
                    width: menuContents.width
                    visible: picker.showResult && studioFonts.pending==="" && text.length>0
                    text: studioFonts.status
                    wrapMode: Text.Wrap
                    padding: 6
                    font.pixelSize: 12
                    color: wine
                }
                RowLayout {
                    width: parent.width
                    Note {
                        Layout.fillWidth: true
                        leftPadding: 8; font.pixelSize: 11
                        text: qsTr("Шрифтов: %1").arg(picker.matches.length)
                        color: win.skin("#765961", "ink")
                    }
                    Note {
                        rightPadding: 8; font.pixelSize: 11
                        text: "Google Fonts"
                        color: win.skin("#765961", "ink")
                    }
                }
            }
        }
    }
    Popup {
        id: filterPanel
        objectName: "fontFilters"
        parent: Overlay.overlay
        z: picker.z + 1
        modal: false; focus: true
        width: Math.min(196, parent ? parent.width - 18 : 196)
        height: filterRows.implicitHeight + 2 * padding
        padding: 6
        readonly property real rightSlot: picker.x + picker.width + 8
        readonly property real leftSlot: picker.x - width - 8
        x: parent && rightSlot + width <= parent.width - 6 ? rightSlot : Math.max(6, leftSlot)
        // Reserve room when near the bottom so opening Styles doesn't move its trigger.
        y: Math.max(6, Math.min(picker.y, (parent ? parent.height : win.height) - 276))
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        onClosed: {
            styleRows.pinned = false
            if (picker.visible) filterButton.forceActiveFocus(Qt.PopupFocusReason)
        }
        background: Rectangle {
            radius: 8
            color: win.skin("#fff4ed", "surface")
            border.color: win.skin("#c58c9b", "edge")
        }
        component FilterRow: AbstractButton {
            id: row
            width: parent.width
            height: 31
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            property string marker: checked ? "✓" : ""
            property int inset: 9
            Accessible.role: checkable ? Accessible.CheckBox : Accessible.Button
            background: Rectangle {
                radius: 4
                color: row.hovered || row.down ? win.skin("#f9e3e3", "surface") : "transparent"
                border.width: row.visualFocus ? 1 : 0
                border.color: win.skin("#ae627d", "edge")
            }
            contentItem: Item {
                Text {
                    anchors.left: parent.left; anchors.leftMargin: row.inset
                    anchors.right: mark.left; anchors.rightMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.text
                    elide: Text.ElideRight
                    font.pixelSize: 13
                    color: win.skin("#502c3e", "ink")
                }
                Text {
                    id: mark
                    anchors.right: parent.right; anchors.rightMargin: 9
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.marker
                    font.pixelSize: 13
                    color: win.skin("#a13b5e", "accent")
                }
            }
        }
        contentItem: Column {
            id: filterRows
            spacing: 2
            FilterRow {
                objectName: "fontCyrillicFilter"
                text: qsTr("Кириллица")
                checkable: true
                checked: picker.onlyCyrillic
                onClicked: picker.onlyCyrillic = checked
            }
            FilterRow {
                objectName: "fontOfflineFilter"
                text: qsTr("Офлайн")
                checkable: true
                checked: picker.onlyOffline
                onClicked: picker.onlyOffline = checked
            }
            Rectangle {
                width: parent.width; height: 1
                color: win.skin("#dfb4b1", "edge")
            }
            Column {
                id: styleRows
                width: parent.width
                property bool pinned: false
                readonly property bool revealed: filterPanel.visible && (pinned || stylesHover.hovered || closeDelay.running)
                HoverHandler {
                    id: stylesHover
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    enabled: filterPanel.visible
                    onHoveredChanged: hovered ? closeDelay.stop() : closeDelay.restart()
                }
                Timer { id: closeDelay; interval: 115 }
                FilterRow {
                    objectName: "fontStylesTrigger"
                    text: qsTr("Стили")
                    marker: styleRows.revealed ? "⌄" : "›"
                    onClicked: styleRows.pinned = !styleRows.pinned
                    Keys.onDownPressed: {
                        styleRows.pinned = true
                        Qt.callLater(() => facesByStyle.itemAt(0).forceActiveFocus())
                    }
                }
                Item {
                    width: parent.width
                    height: styleRows.revealed ? styleList.implicitHeight : 0
                    clip: true
                    enabled: styleRows.revealed
                    visible: height > 0
                    Behavior on height {
                        enabled: picker.motion && !win.themeChanging
                        NumberAnimation { duration: 145; easing.type: Easing.OutCubic }
                    }
                    Column {
                        id: styleList
                        width: parent.width
                        Repeater {
                            id: facesByStyle
                            model: [{id:"", name:qsTr("Все стили")}, {id:"sans", name:qsTr("Без засечек")},
                                    {id:"serif", name:qsTr("С засечками")}, {id:"display", name:qsTr("Декоративные")},
                                    {id:"handwriting", name:qsTr("Рукописные")}, {id:"mono", name:qsTr("Моноширинные")}]
                            FilterRow {
                                required property var modelData
                                objectName: "fontStyle-" + modelData.id
                                height: 24
                                inset: 19
                                text: modelData.name
                                marker: picker.category === modelData.id ? "✓" : ""
                                onClicked: picker.category = modelData.id
                            }
                        }
                    }
                }
            }
            FilterRow {
                objectName: "resetFontFilters"
                text: qsTr("Сбросить")
                visible: picker.filterCount > 0
                height: 25
                onClicked: picker.resetFilters()
            }
        }
    }
    Connections {
        target: studioFonts
        function onApplied() { picker.close() }
    }
}

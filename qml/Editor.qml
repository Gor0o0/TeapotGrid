import QtQuick
import QtCore as Core
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Native
import Teapot 1.0

Item {
    id: editor
    objectName: "workspace"
    Core.Settings {
        id: editorPrefs
        location: Core.StandardPaths.writableLocation(Core.StandardPaths.AppConfigLocation)+"/menu.ini"
        category: "Home"
        property bool motion: true
        property string swatches: "#391e2c,#fffaf3,#d02350,#781934,#cd9963"
    }
    property bool stealth: false
    // 2 = full, 1 = essentials, 0 = only the edge handle.
    property int leftMode: 2
    property int rightMode: 2
    property int bottomMode: 2
    readonly property bool leftOpen: leftMode > 0
    readonly property bool rightOpen: rightMode > 0
    readonly property bool bottomOpen: bottomMode > 0
    readonly property bool leftTight: leftMode === 1
    readonly property bool rightTight: rightMode === 1
    readonly property bool showHandles: !stealth && !previewing
    readonly property int gripDepth: 20
    readonly property int gripRail: showHandles ? gripDepth + 2 : 0
    property bool previewSwitch: false
    readonly property bool motion: editorPrefs.motion && !previewing && !previewSwitch
    readonly property bool minimal: stealth && !previewing
    readonly property real leftSpan: compact ? 192 : 234
    readonly property real rightSpan: compact ? 252 : 286
    readonly property real storySpan: compact ? 98 : 108
    property real topSize: minimal ? 39 : 59
    property real toolMargin: minimal ? 8 : 57
    property real barFade: minimal ? 0 : 1
    SlidePanel on barFade {}
    SlidePanel on toolMargin {}
    property real leftSize: !previewing && !stealth && leftOpen ? (leftTight ? Math.round(leftSpan*.54) : leftSpan) : 0
    property real rightSize: !previewing && !stealth && rightOpen ? (rightTight ? Math.round(rightSpan*.57) : rightSpan) : 0
    property real bottomSize: !previewing && !stealth && bottomOpen ? (bottomMode===1 ? 55 : storySpan) : 0
    component SlidePanel: Behavior {
        enabled: editor.motion
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
    }
    SlidePanel on leftSize {}
    SlidePanel on rightSize {}
    SlidePanel on bottomSize {}
    SlidePanel on topSize {}
    function togglePanel(index) {
        if (!canvasShortcuts || previewing || ribbonFrom>=0 || view.dragging) return
        page.forceActiveFocus(Qt.ShortcutFocusReason)
        if(index===0) leftMode = leftMode === 0 ? 2 : leftMode - 1
        else if(index===1) rightMode = rightMode === 0 ? 2 : rightMode - 1
        else bottomMode = bottomMode === 0 ? 2 : bottomMode - 1
    }
    function toggleStealth() {
        if (!canvasShortcuts || previewing || ribbonFrom>=0 || view.dragging) return
        page.forceActiveFocus(Qt.ShortcutFocusReason)
        stealth=!stealth
    }
    function focusInspector(target,selectText) {
        if (!target.visible) {
            deferredFocus.targetItem=target
            deferredFocus.selectText=selectText
            deferredFocus.restart()
        } else {
            target.forceActiveFocus(Qt.TabFocusReason)
            if (selectText) target.selectAll()
        }
    }
    Timer {
        id: deferredFocus
        property Item targetItem
        property bool selectText: false
        interval: 28; repeat: false
        onTriggered: {
            if (!previewing && !stealth && rightOpen && targetItem && targetItem.visible) {
                targetItem.forceActiveFocus(Qt.ShortcutFocusReason)
                if (selectText) targetItem.selectAll()
            }
        }
    }
    function showInspector() {
        if(stealth) stealth=false
        if (!rightOpen) rightMode=2
        inspector.contentY=0
    }
    Shortcut { sequence:"F9"; enabled:editor.canvasShortcuts && !previewing; onActivated:editor.toggleStealth() }
    Shortcut { sequence:"Ctrl+1"; enabled:editor.canvasShortcuts && !previewing && !stealth; onActivated:editor.togglePanel(0) }
    Shortcut { sequence:"Ctrl+2"; enabled:editor.canvasShortcuts && !previewing && !stealth; onActivated:editor.togglePanel(1) }
    Shortcut { sequence:"Ctrl+3"; enabled:editor.canvasShortcuts && !previewing && !stealth; onActivated:editor.togglePanel(2) }
    property bool compact: width < 1120
    readonly property bool canvasShortcuts: studio.busy === "" && !win.importing &&
        !ocrReview.visible && !ai.visible && !exportOptions.visible && !exportDone.visible && !exportError.visible &&
        !removeDialog.visible && !importDraftMenu.visible && !folder.visible && !colorPicker.opened && !fontPicker.opened && !layerTools.visible && !placementTools.visible && !layerStack.dragging && !expandedLayers.visible
    readonly property var swatches: editorPrefs.swatches.split(",")
    ColorPalette {
        id: colorPicker
        parent: Overlay.overlay
        anchors.centerIn: parent
        pinned: editor.swatches
        onUseColor: value => editor.edit("color",value)
        onPinColor: (i,v) => {
            const next=editor.swatches.slice()
            next[i]=v
            editorPrefs.swatches=next.join(",")
        }
    }
    property bool syncing: false
    property bool texts: false
    property bool previewing: false
    property int ribbonFrom: -1
    property int ribbonTo: -1
    property int priorMode: 0
    property string backgroundQuery: ""
    property string textQuery: ""
    readonly property var visibleBackgrounds: filterMaterials(bg, backgroundQuery, true)
    readonly property int activeBackground: visibleBackgrounds.findIndex(entry => entry.record.file===slide.image.file)
    function revealBackground() {
        if (photos.visible && activeBackground>=0 && activeBackground<photos.count)
            photos.positionViewAtIndex(activeBackground,GridView.Contain)
    }
    onActiveBackgroundChanged: Qt.callLater(revealBackground)
    onTextsChanged: if (!texts) Qt.callLater(revealBackground)
    readonly property var visibleTexts: filterMaterials(drafts, textQuery, false)
    function backgroundName(item, i) {
        return item.name || ("Фон " + (i + 1))
    }
    function filterMaterials(items, query, images) {
        const needle = query.trim().toLocaleLowerCase()
        let result = []
        for (let i=0; i<items.length; ++i) {
            const item = items[i]
            const searchable = images ? backgroundName(item,i) : item.source + " " + item.text
            if (!needle || searchable.toLocaleLowerCase().includes(needle))
                result.push({record: item, originalIndex: i})
        }
        return result
    }
    property Item beforePreview: null
    property int previewSlide: -1
    property int previewLayer: -1

    function togglePreview() {
        previewSwitch=true
        Qt.callLater(function(){editor.previewSwitch=false})
        if (!previewing) {
            beforePreview = win.activeFocusItem
            previewSlide = pos
            previewLayer = studio.selected
            priorMode = mode
            mode = 0
            previewing = true
            page.forceActiveFocus(Qt.OtherFocusReason)
        } else {
            previewing = false
            mode = priorMode
            // Never resume typing on a different slide or layer.
            const target = beforePreview
            beforePreview = null
            if (pos === previewSlide && studio.selected === previewLayer &&
                    target && target.visible && target.enabled && target !== previewButton)
                target.forceActiveFocus(Qt.ShortcutFocusReason)
            else
                page.forceActiveFocus(Qt.ShortcutFocusReason)
        }
    }
    Shortcut {
        sequence: "F6"
        enabled: !previewing && canvasShortcuts
        onActivated: {
            if (!page.activeFocus) {
                page.forceActiveFocus(Qt.ShortcutFocusReason)
                return
            }
            showInspector()
            const target = mode === 0 ? input : mode === 1 ? zoomControl : readControl
            if (target.enabled) focusInspector(target,false)
        }
    }
    Shortcut {
        sequence: "F8"
        enabled: canvasShortcuts
        onActivated: togglePreview()
    }
    Shortcut {
        sequence: "Escape"
        enabled: previewing && canvasShortcuts
        onActivated: togglePreview()
    }
    property string projectName: (doc.name || "") + (doc.done ? "  •  Завершён" : "")
    property int mode: 0
    property bool original: false
    readonly property var sourcePhoto: bg.find(item => item.file === slide.image.original)
    readonly property var inspected: mode===2 && original && sourcePhoto ? sourcePhoto : slide.image
    readonly property bool groupSelected: studio.selection.length > 1
    function editText() {
        mode = 0
        showInspector()
        sync()
        focusInspector(input,true)
    }
    function transferLayers(op) {
        if (layerTools.visible) layerTools.close()
        studio.transfer(op)
        page.forceActiveFocus(Qt.ShortcutFocusReason)
    }
    onModeChanged: { view.hand = false; original = false }
    onSourcePhotoChanged: if (!sourcePhoto) original = false
    Shortcut { sequence: "Ctrl+C"; enabled: page.activeFocus && canvasShortcuts && !previewing && mode===0; onActivated: transferLayers("copy") }
    Shortcut { sequence: "Ctrl+X"; enabled: page.activeFocus && canvasShortcuts && !previewing && mode===0; onActivated: transferLayers("cut") }
    Shortcut { sequence: "Ctrl+V"; enabled: page.activeFocus && canvasShortcuts && !previewing && mode===0; onActivated: transferLayers("paste") }
    property var crop: Qt.rect(.15, .16, .7, .2)
    property real gx: -1
    property real gy: -1
    property bool allImages: true
    property real ratio: Math.max(0.01, (slide.image.h || 1) / (slide.image.w || 1))
    Native.FolderDialog {
        id: folder
        title: "Куда экспортировать PNG"
        onAccepted: studio.output(selectedFolder, allImages)
    }
    property url lastExportFolder
    property int lastExportCount: 0
    property string exportIssue: ""
    Connections {
        target: studio
        function onExportFailed(reason, wasAll) {
            editor.exportIssue = reason
            editor.allImages = wasAll
            exportError.open()
        }
        function onExported(folderUrl, count) {
            editor.lastExportFolder = folderUrl
            editor.lastExportCount = count
            exportDone.open()
        }
    }
    Dialog {
        id: exportOptions
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(420, win.width-36)
        padding: 18
        modal: true
        background: Rectangle { color: "#fff5ed"; border.color: "#bd788d"; radius: 8 }
        contentItem: ColumnLayout {
            spacing: 10
            Note {
                Layout.fillWidth: true
                text: "Экспорт PNG"
                font.family: serif
                font.pixelSize: 24
                font.bold: true
                color: wine
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: line }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Tag {
                    Layout.fillWidth: true
                    text: "Выбранный слайд"
                    enabled: pos >= 0
                    objectName: "exportOnlyTab"
                    hot: !allImages
                    onClicked: allImages = false
                }
                Tag {
                    Layout.fillWidth: true
                    text: "Вся карусель"
                    objectName: "exportAllTab"
                    hot: allImages
                    onClicked: allImages = true
                }
            }
            Note {
                Layout.fillWidth: true
                objectName: "exportSummary"
                text: allImages ? ("Сохранённых слайдов: " + slides.length + ". Порядок как в ленте.") :
                                  (pos < 0 ? "Выберите сохранённый слайд" : "Сохранённый слайд " + (pos+1) + " · " + slides[pos].image.w + " × " + slides[pos].image.h + " px")
                wrapMode: Text.Wrap
                color: "#693749"
            }
            Note {
                Layout.fillWidth: true
                text: studio.editedSlides > 0
                      ? "Экспорт включает только сохранённые версии. Чтобы включить черновые правки, обновите слайды."
                      : "Нумерованные PNG в исходном разрешении. Будет создана отдельная папка."
                wrapMode: Text.Wrap
                font.pixelSize: 12
                color: "#80586a"
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Tag { text: "Отмена"; onClicked: exportOptions.close() }
                Tag {
                    hot: true
                    text: "Выбрать папку"
                    onClicked: { exportOptions.close(); folder.open() }
                }
            }
        }
    }
    Dialog {
        id: exportError
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(420, win.width-36)
        padding: 18
        modal: true
        background: Rectangle { color: "#fff5ed"; border.color: "#bd788d"; radius: 8 }
        contentItem: ColumnLayout {
            spacing: 10
            Note {
                Layout.fillWidth: true
                text: "Не удалось экспортировать"
                font.family: serif
                font.pixelSize: 23
                font.bold: true
                color: wine
            }
            Note {
                Layout.fillWidth: true
                objectName: "exportFailureReason"
                text: editor.exportIssue
                wrapMode: Text.Wrap
                color: wine
            }
            Note {
                Layout.fillWidth: true
                text: "Проект не изменён. Папка с результатом не создана."
                wrapMode: Text.Wrap
                color: "#80586a"
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: line }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Tag { objectName: "exportErrorClose"; text: "К редактору"; onClicked: exportError.close() }
                Tag {
                    objectName: "exportRetry"
                    hot: true
                    text: "Повторить"
                    onClicked: { exportError.close(); exportOptions.open() }
                }
            }
        }
    }
    Dialog {
        id: exportDone
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(420, win.width-36)
        padding: 18
        modal: true
        background: Rectangle { color: "#fff5ed"; border.color: "#bd788d"; radius: 8 }
        contentItem: ColumnLayout {
            spacing: 12
            Note {
                Layout.fillWidth: true
                objectName: "exportDoneCount"
                text: "Сохранено PNG: " + lastExportCount
                font.family: serif
                font.pixelSize: 24
                font.bold: true
                color: wine
            }
            Note {
                Layout.fillWidth: true
                text: (decodeURIComponent(String(lastExportFolder)).split("/").filter(Boolean).pop() || "")
                color: "#80586a"
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: line }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Tag { objectName: "closeExportDone"; text: "Готово"; onClicked: exportDone.close() }
                Tag {
                    text: "Открыть папку"
                    hot: true
                    onClicked: Qt.openUrlExternally(lastExportFolder)
                }
            }
        }
    }
    Dialog {
        id: ocrReview
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        width: Math.min(484, win.width-34)
        padding: 18
        onOpened: recognized.forceActiveFocus()
        onClosed: studio.finishOcr("")
        background: Rectangle { color: "#fff5ed"; border.color: "#bd788d"; radius: 8 }
        contentItem: ColumnLayout {
            spacing: 10
            Note {
                Layout.fillWidth: true
                text: "Распознанный текст"
                font.family: serif
                font.pixelSize: 24
                font.bold: true
                color: wine
            }
            Note {
                Layout.fillWidth: true
                text: "Можно поправить ошибки. Текст появится в материалах, слайд не изменится."
                wrapMode: Text.Wrap
                color: "#80586a"
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 140
                clip: true
                TextArea {
                    id: recognized
                    objectName: "recognizedOcr"
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    color: wine
                    font.pixelSize: 15
                    background: Rectangle { color: "#fffdf9"; radius: 5; border.color: line }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Tag {
                    text: "Отмена"
                    objectName: "discardOcr"
                    onClicked: ocrReview.close()
                }
                Tag {
                    hot: true
                    text: "В материалы"
                    objectName: "saveOcr"
                    enabled: !!recognized.text.trim()
                    onClicked: {
                        studio.finishOcr(recognized.text)
                        texts = true
                        textQuery = ""
                        ocrReview.close()
                    }
                }
            }
        }
        Connections {
            target: studio
            function onOcrReady(text) {
                recognized.text = text
                ocrReview.open()
            }
        }
    }
    component LayerAction: ItemDelegate {
        id: command
        property bool destructive: false
        width: parent.width; height: 27
        padding: 5; leftPadding: 8
        contentItem: Note {
            text: command.text
            color: !command.enabled ? "#a08891" : command.destructive ? "#a8274c" : "#583046"
            font.pixelSize: 12
            opacity: command.enabled ? 1 : .71
        }
        background: Rectangle {
            radius: 4
            color: command.hovered || command.visualFocus ? "#f5dce2" : "transparent"
            border.color: command.visualFocus ? "#ac4968" : "transparent"
        }
    }
    component PlacementCommands: Column {
        spacing: 9
        Row {
            width: parent.width
            spacing: 8
            Note {
                text: "Размер  " + activeLayer.size
                width: 110
                height: 32
                color: wine
            }
            StudioSlider {
                width: parent.width - 120
                height: 32
                objectName: "fontSizeSlider"
                from: 8
                to: 300
                stepSize: 1
                value: activeLayer.size
                onMoved: edit("size", value)
            }
        }
        StudioSection {  width: parent.width; text: "РАЗМЕЩЕНИЕ" }
        RowLayout {
            width: parent.width
            Note { text: "Ширина текста"; color: wine; Layout.fillWidth: true }
            TextField {
                id: widthInput
                objectName: "layerWidthNumber"
                Layout.preferredWidth: 79
                Layout.preferredHeight: 31
                color: wine
                leftPadding: 8; rightPadding: 22
                validator: IntValidator { bottom: 2; top: 100 }
                selectByMouse: false
                Accessible.name: "Ширина текста в процентах"
                Binding on text {
                    when: !widthInput.activeFocus || widthScrub.active
                    value: String(Math.round((activeLayer.width || .8)*100))
                }
                function commit() {
                    const n=Number(text)
                    if (Number.isFinite(n) && text.trim() && !widthScrub.active)
                        editor.edit("width",Math.max(2,Math.min(100,n))/100)
                    text=String(Math.round((activeLayer.width || .8)*100))
                }
                onEditingFinished: commit()
                background: Rectangle { radius: 6; color: "#fffaf6"; border.color: widthInput.activeFocus ? berry : line }
                Note {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    width: 16; height: parent.height
                    color: "#86566a"; text: "%"
                }
                HoverHandler { cursorShape: Qt.SizeHorCursor }
                DragHandler {
                    id: widthScrub
                    target: null
                    yAxis.enabled: false
                    property real initial: 80
                    onActiveChanged: {
                        studio.splitHistory()
                        if (active) initial=Math.round((activeLayer.width || .8)*100)
                    }
                    onActiveTranslationChanged: {
                        if(active) editor.edit("width",Math.max(2,Math.min(100,initial+Math.round(activeTranslation.x/3)))/100)
                    }
                }
                ToolTip.visible: hovered
                ToolTip.delay: 750
                ToolTip.text: "Введите 2–100 или потяните влево/вправо"
            }
        }
        Row {
            width: parent.width
            spacing: 7
            StudioButton {
                text: "Найти место"
                ToolTip.visible: hovered
                ToolTip.text: "Подбирает читаемое место на фоне, не меняя текст, стиль или фон"
                width: (parent.width - parent.spacing) / 2
                enabled: !!activeLayer.text && !activeLayer.hidden
                onClicked: studio.action("auto")
            }
            StudioButton {
                objectName: "placeCenter"
                text: "По центру"
                width: (parent.width - parent.spacing) / 2
                enabled: !!activeLayer.text && !activeLayer.hidden
                onClicked: studio.apply({x:.5, y:.5})
            }
        }
    }
    // The same rows serve the full inspector and the compact flyouts.
    component InspectorFlyout: Popup {
        id: sheet
        required property Item trigger
        required property string heading
        default property alias controls: sheetBody.data
        parent: Overlay.overlay
        padding: 14
        width: 306
        height: sheetBody.implicitHeight+2*padding
        x: Math.max(8,parent.width-editor.rightSize-width-23)
        function alignToTrigger() {
            const middle = trigger.mapToItem(parent,0,trigger.height/2).y
            const limit = parent.height-height-10
            let top = Math.max(10, Math.min(limit,middle-height/2))
            // Choose the nearest clear space once on opening. Keep it still while editing.
            const frame = studio.layerFrame(studio.selected)
            const a = page.mapToItem(parent,frame.x*page.width,frame.y*page.height)
            const b = page.mapToItem(parent,(frame.x+frame.width)*page.width,(frame.y+frame.height)*page.height)
            if (frame.width>0 && x < b.x && x+width > a.x && top < b.y && top+height > a.y) {
                const above = a.y-height-10
                const below = b.y+10
                if (above>=10 && (below>limit || Math.abs(above-top)<Math.abs(below-top))) top=above
                else if (below<=limit) top=below
            }
            y = top
        }
        onOpened: alignToTrigger()
        Connections {
            target: sheet.parent
            enabled: sheet.visible
            function onHeightChanged() { Qt.callLater(sheet.alignToTrigger) }
            function onWidthChanged() { Qt.callLater(sheet.alignToTrigger) }
        }
        modal: true
        dim: false
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        onClosed: if (trigger.visible && trigger.enabled) trigger.forceActiveFocus(Qt.PopupFocusReason)
        background: Rectangle {
            radius: 9; color: "#fff8f1"; border.color: "#b8798a"
            Rectangle { x: 17; width: parent.width-34; height: 3; radius: 1; color: "#a63e61" }
        }
        contentItem: Column {
            id: sheetBody
            spacing: 10
            Row {
                width: parent.width
                Note {
                    width: parent.width-30; height: 28
                    text: sheet.heading; color: wine; font.family: serif
                    font.pixelSize: 17; font.bold: true
                }
                StudioButton {
                    kind: StudioButton.Minor
                    width: 30; height: 28; text: "×"
                    Accessible.name: "Закрыть"
                    onClicked: sheet.close()
                }
            }
        }
    }
    function layerContext(index, item) {
        if (studio.selected!==index && !studio.selection.includes(index)) studio.select(index)
        else if (studio.selected!==index) studio.mark(index,false,true)
        layerTools.openFor(item)
    }
    Popup {
        id: expandedLayers
        parent: Overlay.overlay
        padding: 10
        width: Math.min(328,parent.width-24)
        property int desiredRows: 4
        readonly property int visibleRows: Math.max(1, Math.min(desiredRows,Math.floor((parent.height-112)/32)))
        x: Math.max(8, parent.width-editor.rightSize-width-14)
        y: Math.max(8,Math.min(parent.height-height-8,expandLayerKey.mapToItem(parent,0,0).y))
        height: layerBrowser.implicitHeight+2*padding
        modal: true; dim: false; focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        function reveal() {
            desiredRows=Math.min(11,Math.max(3,slide.layers.length))
            open()
        }
        onOpened: expandedStack.showSelected()
        onClosed: if (expandLayerKey.visible) expandLayerKey.forceActiveFocus(Qt.PopupFocusReason)
        background: Rectangle { radius: 8; color: "#fffaf4"; border.color: "#c78a9c" }
        contentItem: Column {
            id: layerBrowser
            objectName: "expandedLayerBrowser"
            spacing: 7
            RowLayout {
                width: parent.width
                Note {
                    Layout.fillWidth: true; height: 28
                    text: "Слои · " + slide.layers.length
                    font.family: serif; font.bold: true; font.pixelSize: 17; color: wine
                }
                StudioButton {
                    kind: StudioButton.Minor
                    Layout.preferredWidth: 29; Layout.preferredHeight: 28
                    objectName: "closeLayerBrowser"; text: "×"; Accessible.name: "Закрыть список слоёв"
                    onClicked: expandedLayers.close()
                }
            }
            LayerStack {
                id: expandedStack
                objectName: "expandedLayerStack"
                width: parent.width; maxRows: expandedLayers.visibleRows
                rowPrefix: "expanded-"
                layers: slide.layers; selected: studio.selected; marked: studio.selection
                onChoose: (i, extend) => extend ? studio.mark(i,true) : studio.select(i)
                onEye: i => studio.toggleLayerAt(i)
                onRearrange: (from,to) => studio.reorderLayer(from,to)
                onContext: (i,item) => editor.layerContext(i,item)
            }
            Note {
                width: parent.width; height: 15
                text: "Верхний слой спереди  ·  Shift + клик для группы"
                font.pixelSize: 10; color: "#775362"
                elide: Text.ElideRight
            }
        }
    }
    Popup {
        id: layerTools
        parent: Overlay.overlay
        property Item origin: layerMenuKey
        function openFor(item) {
            origin = item || layerMenuKey
            open()
        }
        padding: 8
        width: 218
        height: layerMenuBody.implicitHeight+2*padding
        x: expandedLayers.visible ? Math.max(8,expandedLayers.x-width-8)
                                  : Math.max(8, parent.width-editor.rightSize-width-14)
        y: Math.max(8,Math.min(parent.height-height-8, origin ?
                origin.mapToItem(parent,0,origin.height/2).y-16 : 12))
        modal: true; dim: false; focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        onClosed: if (origin && origin.visible) origin.forceActiveFocus(Qt.PopupFocusReason)
        background: Rectangle { radius: 7; color: "#fffaf4"; border.color: "#c78a9c" }
        contentItem: Column {
            id: layerMenuBody
            objectName: "compactLayerCommands"
            spacing: 2
            Note {
                width: parent.width; height: 20; leftPadding: 8
                text: "СЛОЙ"; font.bold: true; font.pixelSize: 10; font.letterSpacing: .7
                color: "#87586b"
            }
            Row {
                width: parent.width; spacing: 4
                LayerAction {
                    objectName: "layerForward"; width: (parent.width-4)/2
                    text: "↑  Выше"; enabled: studio.selected < slide.layers.length-1
                    onClicked: studio.action("shiftLayer",1)
                }
                LayerAction {
                    objectName: "layerBackward"; width: (parent.width-4)/2
                    text: "↓  Ниже"; enabled: studio.selected > 0
                    onClicked: studio.action("shiftLayer",-1)
                }
            }
            LayerAction {
                objectName: "layerDuplicate"; text: "Дублировать слой"
                enabled: slide.layers.length>0
                onClicked: studio.action("duplicateLayer")
            }
            LayerAction {
                objectName: "layerHide"; text: activeLayer.hidden ? "Показать слой" : "Скрыть слой"
                enabled: slide.layers.length>0
                onClicked: studio.action("toggleLayer")
            }
            Rectangle { width: parent.width; height: 1; color: "#ecd4cf" }
            Note {
                width: parent.width; height: 20; leftPadding: 8
                text: "ПЕРЕНОС"; font.bold: true; font.pixelSize: 10; font.letterSpacing: .7
                color: "#87586b"
            }
            LayerAction { objectName: "cutLayers"; text: "Вырезать"; enabled: !!activeLayer.text; onClicked: editor.transferLayers("cut") }
            LayerAction { objectName: "copyLayers"; text: "Копировать"; enabled: !!activeLayer.text; onClicked: editor.transferLayers("copy") }
            LayerAction { objectName: "pasteLayers"; text: "Вставить"; enabled: studio.canPaste; onClicked: editor.transferLayers("paste") }
            LayerAction {
                objectName: "compactSaveText"; text: "В заготовки"
                enabled: !!String(activeLayer.text || "").trim()
                onClicked: { studio.action("saveText"); layerTools.close() }
            }
            Rectangle { width: parent.width; height: 1; color: "#ecd4cf" }
            LayerAction {
                objectName: "removeLayer"; text: "Удалить слой"; destructive: true
                enabled: slide.layers.length>1
                onClicked: { studio.action("remove"); layerTools.close() }
            }
        }
    }
    InspectorFlyout {
        id: placementTools
        heading: "Размер и положение"
        trigger: placementMenuKey
        PlacementCommands { width: parent.width; objectName: "compactPlacementCommands" }
    }

    component FontTrigger: StudioButton {
        id: trigger
        property point hit: Qt.point(-1,-1)
        // Record the press but leave grabbing, cancellation and activation to Button.
        MouseArea {
            anchors.fill: parent
            onPressed: mouse => {
                trigger.hit = Qt.point(mouse.x,mouse.y)
                mouse.accepted = false
            }
        }
        onCanceled: hit = Qt.point(-1,-1)
        Keys.onPressed: event => {
            hit = Qt.point(-1,-1)
            if (event.key===Qt.Key_Return || event.key===Qt.Key_Enter) {
                event.accepted = true
                if (!event.isAutoRepeat) clicked()
            }
        }
        onClicked: {
            fontPicker.present(trigger, hit.x<0 ? Qt.point(width/2,height) : hit)
            hit = Qt.point(-1,-1)
        }
    }
    FontPicker {
        id: fontPicker
        activeFont: activeLayer.fontId || (activeLayer.serif ? "builtin-serif" : "builtin-sans")
        onBuiltInChosen: function(useSerif) {
            studio.splitHistory()
            studio.apply({ fontId: "", serif: useSerif })
        }
    }
    Dialog {
        id: ai
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(540, editor.width-36)
        modal: true
        padding: 18
        title: "Переписать текст"
        property string before: ""
        property int layer: -1
        function begin() {
            before=String(activeLayer.text || "")
            layer=studio.selected
            draftRewrite.text=before
            open()
        }
        onOpened: draftRewrite.forceActiveFocus()
        background: Rectangle { color: "#fff3eb"; border.color: "#b76c84"; border.width: 2; radius: 12 }
        header: Rectangle {
            height: 52; color: "#533044"; radius: 10
            Note { anchors.fill: parent; anchors.leftMargin: 18; text: ai.title; color: cream; font.family: serif; font.pixelSize: 23; font.bold: true }
        }
        contentItem: ColumnLayout {
            spacing: 10
            Note {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: "Сделайте новую версию рядом с исходной. Автоматический ИИ-рерайт не подключён: встроенный режим работает офлайн и никуда не отправляет текст."
            }
            Note { text: "ИСХОДНИК"; color: wine; font.bold: true; font.pixelSize: 11 }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: editor.height < 630 ? 48 : 70
                TextArea {
                    text: ai.before
                    textFormat: TextEdit.PlainText
                    readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap
                    color: "#674153"
                    background: Rectangle { color: "#f5e1dc"; radius: 6 }
                }
            }
            Note { text: "НОВАЯ ВЕРСИЯ"; color: wine; font.bold: true; font.pixelSize: 11 }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: editor.height < 630 ? 75 : 110
                TextArea {
                    id: draftRewrite
                    objectName: "rewriteDraft"
                    textFormat: TextEdit.PlainText
                    selectByMouse: true; wrapMode: TextEdit.Wrap
                    color: wine
                    background: Rectangle { color: "#fffaf6"; border.color: draftRewrite.activeFocus ? berry : line; radius: 6 }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                StudioButton { text: "Отмена"; onClicked: ai.close() }
                Item { Layout.fillWidth: true }
                StudioButton {
                    text: "Применить к слою"; objectName: "rewriteApply"; kind: StudioButton.Primary
                    enabled: draftRewrite.text !== ai.before && draftRewrite.text.trim().length > 0 && studio.selected === ai.layer
                    onClicked: { editor.edit("text", draftRewrite.text); editor.sync(); ai.close() }
                }
            }
        }
    }
    Shortcut {
        sequence: "Ctrl+Z"
        enabled: !previewing && studio.undoable && canvasShortcuts
        onActivated: keyboardHistory("undo")
    }
    Shortcut {
        sequence: "Ctrl+Shift+Z"
        enabled: !previewing && studio.redoable && canvasShortcuts
        onActivated: keyboardHistory("redo")
    }
    Shortcut {
        sequence: "Ctrl+Y"
        enabled: !previewing && studio.redoable && canvasShortcuts
        onActivated: keyboardHistory("redo")
    }
    function keyboardHistory(op) {
        const typing = input.activeFocus
        const oldText = input.text
        const caret = input.cursorPosition
        const slideIndex = pos
        const layerIndex = studio.selected
        studio.action(op)
        if (!typing) return
        // Apply the history snapshot before a subsequent keystroke reaches the field.
        sync()
        if (slideIndex !== pos || layerIndex !== studio.selected || input.text === oldText) return
        const updated = input.text
        // Keep the caret at the edit boundary, including insertions before repeated letters.
        const tail = oldText.slice(caret)
        if (updated.endsWith(tail)) {
            input.cursorPosition = updated.length - tail.length
        } else {
            let end = updated.length
            let previous = oldText.length
            while (end > 0 && previous > 0 && updated[end-1] === oldText[previous-1]) {
                --end
                --previous
            }
            input.cursorPosition = end
        }
    }
    function edit(k, v) {
        let a = {};
        a[k] = v;
        studio.apply(a);
    }
    function sync() {
        if (input.text === activeLayer.text)
            return
        syncing = true
        input.text = activeLayer.text
        syncing = false
    }
    Connections {
        target: studio
        function onReloadText() {
            Qt.callLater(sync);
        }
    }
    Component.onCompleted: {
        sync()
        page.forceActiveFocus(Qt.OtherFocusReason)
    }
    Connections {
        target: win
        function onPosChanged() {
            view.fit()
            original=false
            crop = Qt.rect(.15,.16,.7,.2)
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0
        anchors.topMargin: editor.topSize
        anchors.bottomMargin: editor.bottomSize
        Rectangle {
            id: leftPane
            objectName: "materialsPane"
            visible: editor.leftSize>0
            clip: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: editor.leftSize
            Layout.maximumWidth: editor.leftSize
            Layout.fillHeight: true
            color: "#fff6ee"
            border.color: "#e5bfc3"
            ColumnLayout {
                anchors.right: parent.right
                anchors.rightMargin: 15
                width: Math.max(0, leftPane.width-(leftTight ? 18 : 30))
                y: 15; height: parent.height-30
                spacing: leftTight ? 7 : 13
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle { width: 9; height: 9; rotation:45; color: berry; border.color: "#ad7d5a" }
                    Note {
                        Layout.fillWidth: true
                        text: "Материалы"
                        font.family: serif
                        font.bold: true
                        font.pixelSize: leftTight ? 12 : compact ? 19 : 22
                        color: wine
                    }
                }
                Note {
                    visible: !leftTight
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: texts ? "Добавьте текст отдельным слоем или замените выделенный." :
                                  "Выберите фон. Текст и его положение не изменятся."
                    font.pixelSize: 12
                    color: "#7a4d5e"
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    StudioButton {
                        Layout.fillWidth: true
                        objectName: "backgroundMaterials"
                        text: leftTight ? "Фоны" : "Фоны  " + bg.length
                        selected: !texts
                        onClicked: texts = false
                    }
                    StudioButton {
                        Layout.fillWidth: true
                        objectName: "textMaterials"
                        text: leftTight ? "Текст" : "Тексты  " + drafts.length
                        selected: texts
                        onClicked: texts = true
                    }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: line }
                RowLayout {
                    visible: !leftTight
                    Layout.fillWidth: true
                    spacing: 4
                    TextField {
                        id: materialSearch
                        objectName: "materialSearch"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 31
                        text: texts ? textQuery : backgroundQuery
                        placeholderText: texts ? "Найти текст…" : "Найти фон…"
                        font.pixelSize: 12
                        color: wine
                        leftPadding: 8
                        selectByMouse: true
                        onTextEdited: {
                            if (texts) textQuery = text
                            else backgroundQuery = text
                        }
                        background: Rectangle {
                            color: "#fffaf7"
                            radius: 5
                            border.color: materialSearch.activeFocus ? wine : line
                        }
                    }
                    StudioButton {
                        text: "×"
                        implicitHeight: 31
                        implicitWidth: 29
                        objectName: "clearMaterialSearch"
                        visible: materialSearch.text !== ""
                        Accessible.name: "Очистить поиск"
                        onClicked: {
                            if (texts) textQuery = ""
                            else backgroundQuery = ""
                            materialSearch.forceActiveFocus()
                        }
                    }
                }
                Rectangle {
                    objectName: "materialEmpty"
                    visible: texts ? !visibleTexts.length : !visibleBackgrounds.length
                    Layout.fillWidth: true
                    implicitHeight: emptyBody.implicitHeight + 20
                    color: "#f7e9e3"
                    radius: 7
                    border.color: "#eaccc7"
                    Column {
                        id: emptyBody
                        x: 10
                        y: 10
                        width: parent.width - 20
                        spacing: 5
                        Note {
                            width: parent.width
                            text: (texts ? drafts.length : bg.length) ? "Ничего не найдено" :
                                  (texts ? "Текстов пока нет" : "Фонов пока нет")
                            font.bold: true
                            color: wine
                        }
                        Note {
                            width: parent.width
                            wrapMode: Text.Wrap
                            font.pixelSize: 12
                            color: "#75495f"
                            text: (texts ? drafts.length : bg.length) ? "Проверьте запрос или очистите поиск." :
                                (texts ? "Перенесите слой в материалы или извлеките текст с изображения." :
                                         "Добавьте изображения через импорт.")
                        }
                    }
                }
                GridView {
                    id: photos
                    objectName: "backgroundGrid"
                    visible: !texts
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    clip: true
                    cellWidth: leftTight ? width : width / 2
                    cellHeight: leftTight ? 78 : compact ? 90 : 108
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    model: visibleBackgrounds
                    delegate: Rectangle {
                        id: materialTile
                        readonly property bool inUse: modelData.record.file === slide.image.file
                        width: photos.cellWidth - 7
                        height: photos.cellHeight - 7
                        color: cream
                        radius: 5
                        border.width: 2
                        border.color: inUse ? berry : tileHit.containsMouse ? "#be7c8b" : line
                        Image {
                            anchors.fill: parent
                            anchors.margins: 4
                            anchors.bottomMargin: 23
                            source: thumb(modelData.record)
                            sourceSize.width: 166
                            asynchronous: true
                            cache: false
                            clip: true
                            verticalAlignment: Image.AlignBottom
                            fillMode: Image.PreserveAspectCrop
                        }
                        MouseArea {
                            anchors.fill: parent
                            id: tileHit
                            objectName: "bg" + modelData.originalIndex
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            ToolTip.visible: containsMouse && nameLabel.truncated
                            ToolTip.delay: 450
                            ToolTip.text: backgroundName(modelData.record, modelData.originalIndex)
                            onClicked: if (modelData.record.file !== slide.image.file) studio.changeBg(modelData.originalIndex)
                        }
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 3
                            height: 18
                            radius: 3
                            color: materialTile.inUse ? "#982744" : "#f7e8e4"
                            Note {
                                id: nameLabel
                                anchors.fill: parent
                                anchors.leftMargin: 4
                                anchors.rightMargin: 4
                                font.pixelSize: 10
                                color: materialTile.inUse ? "#fff6ee" : "#67394e"
                                text: backgroundName(modelData.record, modelData.originalIndex)
                            }
                        }
                        Note {
                            visible: materialTile.inUse
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.margins: 6
                            width: 18
                            height: 18
                            horizontalAlignment: Text.AlignHCenter
                            font.bold: true
                            color: "white"
                            text: "✓"
                            z: 2
                            Rectangle {
                                anchors.fill: parent
                                radius: 9
                                color: "#982744"
                                z: -1
                            }
                            Accessible.name: "Текущий фон слайда"
                        }
                        StudioButton {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            text: "×"
                            implicitHeight: 22
                            implicitWidth: 22
                            Accessible.name: "Убрать фон из материалов"
                            onClicked: studio.action("assets", modelData.originalIndex)
                            ToolTip.visible: hovered
                            ToolTip.text: "Убрать из заготовок"
                        }
                    }
                }
                ListView {
                    id: textDrafts
                    visible: texts
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    model: visibleTexts
                    clip: true
                    spacing: 7
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    delegate: Rectangle {
                        color: "#fffaf7"
                        border.color: line
                        radius: 5
                        width: textDrafts.width - 6
                        height: 112
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 7
                            spacing: 3
                            RowLayout {
                                Layout.fillWidth: true
                                Note {
                                    text: modelData.record.source
                                    font.bold: true
                                    color: wine
                                    font.pixelSize: 11
                                    Layout.fillWidth: true
                                }
                                StudioButton {
                                    text: "×"
                                    implicitWidth: 24
                                    implicitHeight: 22
                                    Accessible.name: "Удалить текст из материалов"
                                    onClicked: studio.action("texts", modelData.originalIndex)
                                }
                            }
                            Note {
                                text: modelData.record.text
                                wrapMode: Text.Wrap
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                maximumLineCount: 2
                                font.pixelSize: 12
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                StudioButton {
                                    Layout.fillWidth: true
                                    implicitHeight: 26
                                    leftPadding: 2
                                    rightPadding: 2
                                    Layout.preferredWidth: 0
                                    objectName: "draftAdd" + modelData.originalIndex
                                    text: "＋ Слой"
                                    onClicked: {
                                        studio.action("addDraft", modelData.originalIndex)
                                        mode = 0
                                    }
                                }
                                StudioButton {
                                    Layout.fillWidth: true
                                    implicitHeight: 26
                                    leftPadding: 2
                                    rightPadding: 2
                                    Layout.preferredWidth: 0
                                    objectName: "draftReplace" + modelData.originalIndex
                                    text: "Заменить"
                                    onClicked: {
                                        studio.action("paste", modelData.originalIndex)
                                        mode = 0
                                    }
                                }
                            }
                        }
                    }
                }
                StudioButton {
                    kind: StudioButton.Import
                    Layout.fillWidth: true
                    objectName: "extra"
                    text: compact || leftTight ? "＋ Импорт" : "＋ Добавить материалы"
                    onClicked: win.beginImport()
                }
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: "#352834"
            gradient: Gradient {
                GradientStop { position: 0; color: "#302630" }
                GradientStop { position: 1; color: "#40303d" }
            }
            Item {
                anchors.fill: parent
                visible: !previewing && !editor.stealth
                Repeater {
                    model: 4
                    Item {
                        readonly property bool onRightEdge: index % 2 === 1
                        readonly property bool lower: index > 1
                        x: onRightEdge ? parent.width - width - 19 : 19
                        y: lower ? parent.height - height - 23 : 55
                        width: 19
                        height: 19
                        opacity: .63
                        Rectangle {
                            width: 14; height: 1
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.lower ? 15 : 3
                            color: "#98758a"
                        }
                        Rectangle {
                            width: 1; height: 14
                            anchors.verticalCenter: parent.verticalCenter
                            x: parent.onRightEdge ? 15 : 3
                            color: "#98758a"
                        }
                    }
                }
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !previewing && !editor.stealth
                y: 46
                width: parent.width - 26
                height: 1
                color: "#614959"
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !previewing && editor.barFade>0
                opacity: editor.barFade
                enabled: !editor.minimal
                y: editor.toolMargin-51
                spacing: 4
                StudioButton {
                    kind: StudioButton.Mode
                    objectName: "textMode"
                    text: "Текст"
                    selected: mode === 0
                    onClicked: mode = 0
                }
                StudioButton {
                    kind: StudioButton.Mode
                    objectName: "backgroundMode"
                    text: "Фон"
                    selected: mode === 1
                    onClicked: mode = 1
                }
                StudioButton {
                    kind: StudioButton.Mode
                    objectName: "ocrMode"
                    text: "Область OCR"
                    selected: mode === 2
                    onClicked: mode = 2
                }
                Item {
                    width: 13
                    height: 35
                    Rectangle { anchors.centerIn: parent; width: 1; height: 19; color: "#775969" }
                }
                StudioButton {
                    kind: StudioButton.Toggle
                    text: "Сетка"
                    enabled: mode !== 2
                    selected: grid && mode !== 2
                    onClicked: grid = !grid
                }
                StudioButton {
                    kind: StudioButton.Toggle
                    id: snap
                    text: "Привязка"
                    enabled: mode !== 2
                    checkable: true
                    checked: true
                    selected: checked
                }
            }
            BackgroundJumps {
                anchors.fill: parent
                anchors.leftMargin: editor.gripRail
                anchors.rightMargin: editor.gripRail
                anchors.bottomMargin: editor.gripRail
                visible: !previewing
                items: editor.visibleBackgrounds
                active: editor.activeBackground
                spare: (width-page.width)/2
                footerRoom: (width-viewTools.width)/2
                midY: view.y+view.height/2
                onChoose: originalIndex => {
                    if (!editor.canvasShortcuts) return
                    studio.changeBg(originalIndex,true)
                    editor.original=false
                    crop=Qt.rect(.15,.16,.7,.2)
                    page.forceActiveFocus(Qt.MouseFocusReason)
                }
            }
            Row {
                id: viewTools
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 2 + editor.gripRail
                spacing: 4
                Note {
                    height: 26
                    color: "#ebced9"
                    font.pixelSize: 12
                    text: compact ? "Вид" : "Просмотр"
                }
                StudioButton {
                    kind: StudioButton.Header
                    objectName: "viewOut"; text: "−"; width: 32; height: 26
                    enabled: view.factor>1
                    Accessible.name: "Уменьшить просмотр"
                    onClicked: view.change(view.factor/1.4)
                }
                Note {
                    height: 26; width: 47
                    horizontalAlignment: Text.AlignHCenter
                    color: cream
                    font.pixelSize: 13
                    text: Math.round(view.factor*100)+"%"
                }
                StudioButton {
                    kind: StudioButton.Header
                    objectName: "viewIn"; text: "+"; width: 32; height: 26
                    enabled: view.factor<6
                    Accessible.name: "Увеличить просмотр"
                    onClicked: view.change(view.factor*1.4)
                }
                StudioButton {
                    kind: StudioButton.Header
                    objectName: "fit"; text: "Вписать"; height: 26
                    onClicked: view.fit()
                }
                StudioButton {
                    kind: StudioButton.Mode
                    objectName: "hand"; text: "Рука"; height: 26
                    enabled: view.factor>1
                    selected: view.hand
                    ToolTip.visible: hovered
                    ToolTip.text: "Перемещайте вид мышью или зажмите среднюю кнопку"
                    onClicked: view.hand=!view.hand
                }
                Note {
                    height: 26; color: "#ebced9"; font.pixelSize: 12
                    text: "  "+slide.image.w+" × "+slide.image.h
                }
            }
            Item {
                id: view
                objectName: "viewport"
                anchors.fill: parent
                anchors.topMargin: previewing ? 14 : editor.toolMargin
                anchors.bottomMargin: 30 + editor.gripRail
                anchors.leftMargin: 15
                anchors.rightMargin: 15
                clip: true
                property real factor: 1
                property bool hand: false
                readonly property bool dragging: pageGesture.pressed || panGesture.pressed
                property real panX: 0
                property real panY: 0
                function bound(offset, size, available) {
                    const limit=Math.max(0,(size-available)/2)
                    return Math.max(-limit, Math.min(limit,offset))
                }
                function fit() { factor=1; panX=0; panY=0; hand=false }
                function change(z, cx, cy) {
                    let next=Math.min(6,Math.max(1,z))
                    if(next<1.001) { fit(); return }
                    const x=(cx===undefined?0:cx-width/2)
                    const y=(cy===undefined?0:cy-height/2)
                    const k=next/factor
                    const px=x+(page.x+page.width/2-width/2-x)*k
                    const py=y+(page.y+page.height/2-height/2-y)*k
                    factor=next
                    panX=bound(px,page.width,width)
                    panY=bound(py,page.height,height)
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => {
                        if(wheel.angleDelta.y!==0) view.change(view.factor*(wheel.angleDelta.y>0?1.2:1/1.2),wheel.x,wheel.y)
                        wheel.accepted=true
                    }
                }
            Item {
                id: page
                objectName: "page"
                activeFocusOnTab: true
                Accessible.name: "Холст слайда"
                function nudge(event) {
                    if (editor.minimal && event.key===Qt.Key_Escape) { toggleStealth(); event.accepted=true;return }
                    if (previewing) {
                        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right)
                            studio.choose(pos + (event.key === Qt.Key_Left ? -1 : 1))
                        else if (event.key === Qt.Key_Home || event.key === Qt.Key_End)
                            studio.choose(event.key === Qt.Key_Home ? 0 : slides.length-1)
                        else return
                        event.accepted = true
                        return
                    }
                    if (mode === 2 || (mode === 0 && (!activeLayer.text || activeLayer.hidden)))
                        return
                    const horizontal = (event.key === Qt.Key_Left ? -1 : event.key === Qt.Key_Right ? 1 : 0)
                    const vertical = (event.key === Qt.Key_Up ? -1 : event.key === Qt.Key_Down ? 1 : 0)
                    if (!horizontal && !vertical)
                        return
                    const step = event.modifiers & Qt.ShiftModifier ? 10 : 1
                    const bx = mode === 0 ? activeLayer.x : 0.5 + slide.dx
                    const by = mode === 0 ? activeLayer.y : 0.5 + slide.dy
                    studio.move(mode === 0 ? studio.selected : -1,
                                bx + horizontal * step / slide.image.w,
                                by + vertical * step / slide.image.h, false)
                    event.accepted = true
                }
                Keys.onPressed: event => nudge(event)
                height: Math.max(1, Math.min(view.height, view.width * ratio))*view.factor
                width: height / ratio
                x: (view.width-width)/2+view.bound(view.panX,width,view.width)
                y: (view.height-height)/2+view.bound(view.panY,height,view.height)
                clip: true
                Rectangle { anchors.fill: parent; color: "#f7e7db" }
                Image {
                    width: page.width * (mode === 2 ? 1 : slide.zoom)
                    height: page.height * (mode === 2 ? 1 : slide.zoom)
                    x: mode === 2 ? 0 : (page.width - width) / 2 + slide.dx * page.width
                    y: mode === 2 ? 0 : (page.height - height) / 2 + slide.dy * page.height
                    objectName: "photoView"
                    readonly property bool detail: view.factor > 1 && Math.max(inspected.w,inspected.h)>1280
                    source: inspected.file ? studio.base + inspected.file + (detail ? "" : ".1280.png") : ""
                    autoTransform: detail
                    sourceSize: detail ? Qt.size(2560,2560) : Qt.size(-1,-1)
                    fillMode: Image.PreserveAspectFit
                    cache: false
                    asynchronous: true
                }
                TypePreview {
                    readonly property real down: Math.max(1,Math.max(page.width,page.height)/1800)
                    width: page.width/down
                    height: page.height/down
                    transformOrigin: Item.TopLeft
                    scale: down
                    visible: mode !== 2
                    layers: mode === 2 ? [] : slide.layers
                }
                Repeater {
                    model: grid && !previewing && mode !== 2 ? 9 : 0
                    Item {
                        anchors.fill: parent
                        Rectangle {
                            x: (index + 1) * parent.width / 10
                            width: 1
                            height: parent.height
                            color: "#779d495d"
                        }
                        Rectangle {
                            y: (index + 1) * parent.height / 10
                            height: 1
                            width: parent.width
                            color: "#779d495d"
                        }
                    }
                }
                Rectangle {
                    visible: gx >= 0
                    x: gx * page.width
                    width: 2
                    height: page.height
                    color: berry
                }
                Rectangle {
                    visible: gy >= 0
                    y: gy * page.height
                    height: 2
                    width: page.width
                    color: berry
                }
                Repeater {
                    model: mode === 2 ? (inspected.words || []) : []
                    Rectangle {
                        x: modelData.x * page.width / slide.image.w
                        y: modelData.y * page.height / slide.image.h
                        width: modelData.w * page.width / slide.image.w
                        height: modelData.h * page.height / slide.image.h
                        color: "#22ffda99"
                        border.color: "#e4a957"
                        MouseArea {
                            anchors.fill: parent
                            onClicked: crop = Qt.rect((parent.x - 2) / page.width, (parent.y - 2) / page.height, (parent.width + 4) / page.width, (parent.height + 4) / page.height)
                        }
                    }
                }
                Rectangle {
                    visible: mode === 2
                    x: crop.x * page.width
                    y: crop.y * page.height
                    width: crop.width * page.width
                    height: crop.height * page.height
                    color: "#29c62052"
                    border.color: berry
                    border.width: 2
                }
                Repeater {
                    model: !previewing && mode===0 && editor.groupSelected ? studio.selection : []
                    Rectangle {
                        readonly property rect frame: {
                            const item=slide.layers[modelData]
                            return item ? studio.layerFrame(modelData) : Qt.rect(0,0,0,0)
                        }
                        x: frame.x*page.width; y: frame.y*page.height
                        width: frame.width*page.width; height: frame.height*page.height
                        border.color: "#bc1d52"; border.width: 2
                        color: "#16dc2154"
                    }
                }
                Rectangle {
                    objectName: "layerBounds"
                    readonly property rect selectedFrame: {
                        // Read the active layer so moves and style changes update this frame.
                        const selectedLayer = activeLayer
                        return selectedLayer.text ? studio.layerFrame(studio.selected) : Qt.rect(0,0,0,0)
                    }
                    x: selectedFrame.x * page.width
                    y: selectedFrame.y * page.height
                    width: selectedFrame.width * page.width
                    height: selectedFrame.height * page.height
                    visible: !previewing && mode === 0 && width > 0 && height > 0 && (page.activeFocus || gx >= 0 || gy >= 0)
                    color: "transparent"
                    border.color: "#c82250"
                    border.width: 1
                    Rectangle {
                        width: parent.width - 2
                        height: parent.height - 2
                        anchors.centerIn: parent
                        color: "transparent"
                        border.color: "#fff2e9"
                        border.width: 1
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: !previewing
                    id: pageGesture
                    propagateComposedEvents: true
                    property real ax
                    property real ay
                    property real ox
                    property real oy
                    property int draggedLayer: -1
                    property bool collapse: false
                    onPressed: m => {
                        collapse = false
                        ax = m.x / width
                        ay = m.y / height
                        draggedLayer = mode === 0 ? studio.layerAt(ax, ay) : -1
                        if (mode===0 && draggedLayer>=0) {
                            const toggle=!!(m.modifiers & (Qt.ShiftModifier|Qt.ControlModifier))
                            collapse=!toggle && editor.groupSelected && studio.selection.includes(draggedLayer)
                            studio.mark(draggedLayer,toggle,true)
                            if (toggle) draggedLayer=-1
                        } else if(mode===0 && editor.groupSelected) studio.select(studio.selected)
                        const current = mode === 0 && draggedLayer >= 0 ? slide.layers[draggedLayer] : ({})
                        ox = mode === 0 ? (current.x || 0) : .5 + slide.dx
                        oy = mode === 0 ? (current.y || 0) : .5 + slide.dy
                        if (mode !== 2)
                            page.forceActiveFocus(Qt.MouseFocusReason)
                        studio.splitHistory()
                    }
                    onPositionChanged: m => {
                        if (!pressed)
                            return;
                        let x = Math.max(0, Math.min(1, m.x / width)), y = Math.max(0, Math.min(1, m.y / height));
                        if (mode === 2) {
                            crop = Qt.rect(Math.min(ax, x), Math.min(ay, y), Math.abs(ax - x), Math.abs(ay - y));
                            return;
                        }
                        if (mode === 0 && draggedLayer < 0)
                            return
                        collapse=false
                        let p = studio.move(mode === 0 ? draggedLayer : -1, ox + x - ax, oy + y - ay, snap.checked);
                        gx = p.gx;
                        gy = p.gy;
                    }
                    onClicked: m => {
                        if (mode === 2)
                            m.accepted = false;
                    }
                    function clearGuides() {
                        gx = -1
                        gy = -1
                        studio.splitHistory()
                    }
                    onDoubleClicked: m => { if (mode===0 && draggedLayer>=0) editor.editText() }
                    onReleased: { if (collapse) studio.select(studio.selected); clearGuides() }
                    onCanceled: clearGuides()
                    cursorShape: mode === 2 ? Qt.CrossCursor : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                }
            }
                StudioButton {
                    objectName: "startText"
                    visible: mode===0 && !previewing && !activeLayer.text && !input.activeFocus && !view.hand
                    anchors.centerIn: parent
                    kind: StudioButton.Primary
                    text: "＋  Ввести текст"
                    onClicked: editor.editText()
                }
                MouseArea {
                    anchors.fill: parent
                    id: panGesture
                    enabled: view.factor>1
                    acceptedButtons: view.hand ? (Qt.LeftButton | Qt.MiddleButton) : Qt.MiddleButton
                    cursorShape: pressed ? Qt.ClosedHandCursor : view.hand ? Qt.OpenHandCursor : Qt.ArrowCursor
                    property point origin
                    property point initial
                    onPressed: mouse => {
                        origin=Qt.point(mouse.x,mouse.y)
                        initial=Qt.point(page.x+(page.width-view.width)/2,page.y+(page.height-view.height)/2)
                    }
                    onPositionChanged: mouse => {
                        if (!pressed) return
                        view.panX=view.bound(initial.x+mouse.x-origin.x,page.width,view.width)
                        view.panY=view.bound(initial.y+mouse.y-origin.y,page.height,view.height)
                    }
                }
            }
        }
        Rectangle {
            id: rightPane
            objectName: "toolsPane"
            visible: editor.rightSize>0
            clip: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: editor.rightSize
            Layout.maximumWidth: editor.rightSize
            Layout.fillHeight: true
            color: "#fff6ee"
            border.color: "#e5bfc3"
            // Artwork stays on the paper, not on the scrolling tools.
            Image {
                objectName: "inspectorTeaPattern"
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: Math.min(parent.width, 270)
                height: width * (196 / 270)
                source: "InspectorTea.svg"
                opacity: .76
                fillMode: Image.PreserveAspectFit
            }
            Flickable {
                id: inspector
                objectName: "textInspector"
                Keys.onEscapePressed: event => {
                    if (canvasShortcuts && !previewing)
                        page.forceActiveFocus(Qt.ShortcutFocusReason)
                    else
                        event.accepted = false
                }
                x: 9; y: 12
                width: Math.max(0, rightPane.width-18)
                height: parent.height-24
                clip: true
                contentWidth: width
                contentHeight: panel.height
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                Connections {
                    target: editor
                    function onModeChanged() { inspector.contentY = 0 }
                }
                Column {
                    id: panel
                    spacing: win.height < 720 ? 4 : 8
                    width: parent.width - 6
                    Note {
                        width: parent.width
                        height: 32
                        text: [compact || rightTight ? "Текст" : "Текст слоя", rightTight ? "Фон" : "Положение фона", rightTight ? "OCR" : "Распознавание"][mode]
                        StudioButton {
                            visible: mode===0
                            objectName: "editLayer"
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            height: 29
                            focusPolicy: Qt.ClickFocus
                            text: rightTight ? "✎" : activeLayer.text ? "Изменить" : "Написать"
                            Accessible.name: "Редактировать текст"
                            kind: StudioButton.Primary
                            onClicked: editor.editText()
                        }
                        font.family: serif
                        font.bold: true
                        font.pixelSize: rightTight ? 14 : compact ? 19 : 22
                        leftPadding: 17
                        color: wine
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; rotation:45; color: berry; border.color:"#ad7d5a" }
                    }
                    Note {
                        visible: mode !== 0
                        width: parent.width; height: 17
                        font.pixelSize: 11; font.bold: true; color: "#80546c"
                        text: mode === 1 ? backgroundName(slide.image, pos) : "РАСПОЗНАВАНИЕ · RU / EN"
                    }
                    Column {
                        id: layerPanel
                        visible: mode === 0
                        width: parent.width
                        spacing: 5
                        RowLayout {
                            width: parent.width; spacing: 4
                            StudioButton {
                                id: expandLayerKey
                                objectName: "expandLayers"
                                kind: StudioButton.Minor
                                Layout.fillWidth: true; Layout.preferredHeight: 25
                                text: (groupSelected ? "Выбрано " + studio.selection.length : "Слои " + slide.layers.length) + " ↗"
                                Accessible.name: "Развернуть список текстовых слоёв"
                                ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                                contentItem: Note {
                                    text: expandLayerKey.text
                                    color: "#78344f"; font.bold: true; font.pixelSize: 11
                                    horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                }
                                onClicked: expandedLayers.reveal()
                            }
                            StudioButton {
                                objectName: "newLayer"
                                kind: StudioButton.Minor
                                Layout.preferredWidth: rightTight ? 25 : 66
                                Layout.preferredHeight: 25
                                text: rightTight ? "+" : "+  Текст"
                                Accessible.name: "Создать текстовый слой"
                                ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                                onClicked: { studio.action("add"); editor.editText() }
                            }
                            StudioButton {
                                id: layerMenuKey
                                objectName: "layerMenuKey"
                                kind: StudioButton.Minor
                                Layout.preferredWidth: 26; Layout.preferredHeight: 25
                                text: "⋯"
                                Accessible.name: "Действия слоя"
                                ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                                selected: layerTools.visible
                                onClicked: layerTools.openFor(layerMenuKey)
                            }
                        }
                        LayerStack {
                            id: layerStack
                            objectName: "layerStack"
                            width: parent.width
                            layers: slide.layers
                            selected: studio.selected
                            marked: studio.selection
                            tight: rightTight
                            onChoose: (i, extend) => extend ? studio.mark(i,true) : studio.select(i)
                            onEye: i => studio.toggleLayerAt(i)
                            onContext: (i,item) => editor.layerContext(i,item)
                            onRearrange: (from, to) => studio.reorderLayer(from,to)
                        }
                        Note {
                            visible: !rightTight
                            width: parent.width; height: 15
                            font.pixelSize: 10; color: "#775362"
                            text: "Верхний слой спереди  ·  Shift + клик для группы"
                            elide: Text.ElideRight
                        }
                    }
                    StudioSection { visible: mode===0 && !rightTight; width: parent.width; text: "СОДЕРЖАНИЕ" }
                    ScrollView {
                        objectName: "captionViewport"
                        visible: mode === 0
                        width: parent.width
                        height: rightTight ? (compact ? 64 : 76) : win.height < 720 ? 66 : 80
                        TextArea {
                            id: input
                            objectName: "caption"
                            placeholderText: "Пишите здесь — текст появится на слайде"
                            Accessible.name: "Изменить текст активного слоя"
                            wrapMode: TextEdit.Wrap
                            selectByMouse: true
                            font.pixelSize: 16
                            color: wine
                            Keys.onPressed: event => {
                                if (!editor.canvasShortcuts || input.inputMethodComposing) return
                                const redo = event.matches(StandardKey.Redo) ||
                                    (event.key === Qt.Key_Z && event.modifiers === (Qt.ControlModifier | Qt.ShiftModifier))
                                if (redo || event.matches(StandardKey.Undo)) {
                                    editor.keyboardHistory(redo ? "redo" : "undo")
                                    event.accepted = true
                                }
                            }
                            onActiveFocusChanged: studio.splitHistory()
                            onTextChanged: if (!editor.syncing && activeFocus && text !== activeLayer.text)
                                edit("text", text)
                            background: Rectangle {
                                radius: 5
                                color: "#fffdfb"
                                border.width: input.activeFocus ? 2 : 1
                                border.color: input.activeFocus ? "#aa254e" : line
                            }
                        }
                    }
                    Row {
                        visible: mode === 0 && !rightTight
                        width: parent.width
                        spacing: 6
                        StudioButton {
                            text: "В заготовки"
                            width: (parent.width - parent.spacing) / 2
                            onClicked: studio.action("saveText")
                        }
                        StudioButton {
                            objectName: "rewriteText"
                            text: "Переписать"
                            width: (parent.width - parent.spacing) / 2
                            enabled: !!String(activeLayer.text || "").trim()
                            onClicked: ai.begin()
                        }
                    }
                    Column {
                        id: shortcuts
                        visible: mode===0 && rightTight
                        width: parent.width
                        spacing: 5
                        StudioButton {
                            width: parent.width; height: 28
                            kind: StudioButton.Minor
                            objectName: "compactRewrite"
                            text: "Переписать"
                            enabled: !!String(activeLayer.text || "").trim()
                            onClicked: ai.begin()
                        }
                        StudioSection { width: parent.width; text: "ОФОРМЛЕНИЕ" }
                        FontTrigger {
                            objectName: "compactFont"
                            width: parent.width; height: 32
                            text: "Шрифт  ▾"
                            Accessible.description: "Выбрать шрифт для текущего слоя"
                        }
                        Row {
                            width: parent.width
                            spacing: 4
                            StudioButton {
                                width: (parent.width-8)/3; height: 30
                                objectName: "compactBold"
                                text: "Ж"
                                selected: !!activeLayer.bold
                                Accessible.name: "Полужирный"
                                onClicked: edit("bold", !activeLayer.bold)
                            }
                            StudioButton {
                                width: (parent.width-8)/3; height: 30
                                objectName: "compactItalic"
                                text: "К"
                                selected: !!activeLayer.italic
                                Accessible.name: "Курсив"
                                onClicked: edit("italic", !activeLayer.italic)
                            }
                            StudioButton {
                                width: (parent.width-8)/3; height: 30
                                objectName: "compactAlign"
                                text: ["⇤", "≡", "⇥"][activeLayer.align || 0]
                                Accessible.name: "Выравнивание текста"
                                ToolTip.visible: hovered; ToolTip.delay: 400
                                ToolTip.text: Accessible.name
                                onClicked: edit("align", ((activeLayer.align || 0)+1)%3)
                            }
                        }
                        StudioButton {
                            objectName: "compactPalette"
                            width: parent.width; height: 31
                            leftPadding: 18
                            text: "Палитра"
                            Accessible.description: "Цвет текста "+activeLayer.color
                            Rectangle {
                                x: 10; anchors.verticalCenter: parent.verticalCenter
                                width: 15; height: 15; radius: 8
                                color: activeLayer.color || "#391e2c"
                                border.color: "#ad7883"
                            }
                            onClicked: colorPicker.begin(activeLayer.color || "#391e2c")
                        }
                        StudioButton {
                            id: placementMenuKey
                            objectName: "placementMenuKey"
                            width: parent.width; height: 46
                            kind: StudioButton.Minor
                            selected: placementTools.visible
                            text: "Размер и место"
                            Accessible.name: "Размер шрифта, ширина и положение текста"
                            contentItem: Column {
                                Note {
                                    width: parent.width; height: 23
                                    text: "Параметры  ⋯"
                                    font.pixelSize: 13; font.bold: true
                                    color: placementTools.visible ? cream : wine
                                    horizontalAlignment: Text.AlignHCenter
                                }
                                Note {
                                    width: parent.width; height: 17
                                    text: activeLayer.size+" px   ·   "+Math.round(100*(activeLayer.width||.8))+" %"
                                    font.pixelSize: 11
                                    color: placementTools.visible ? cream : "#714058"
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }
                            onClicked: placementTools.open()
                        }
                    }

                    StudioSection { visible: mode===0 && !rightTight; width: parent.width; text: "ОФОРМЛЕНИЕ" }
                    Row {
                        visible: mode === 0 && !rightTight
                        width: parent.width
                        spacing: 5
                        FontTrigger {
                            objectName: "fontPickerButton"
                            text: "Шрифт  ▾"
                            Accessible.description: "Выбрать шрифт для текущего текстового слоя"
                            width: parent.width - 117
                        }
                        StudioButton {
                            text: "Ж"
                            selected: !!activeLayer.bold
                            onClicked: edit("bold", !activeLayer.bold)
                        }
                        StudioButton {
                            text: "К"
                            selected: !!activeLayer.italic
                            onClicked: edit("italic", !activeLayer.italic)
                        }
                        StudioButton {
                            text: ["⇤", "≡", "⇥"][activeLayer.align || 0]
                            onClicked: edit("align", (activeLayer.align + 1) % 3)
                        }
                    }
                    RowLayout {
                        visible: mode === 0 && !rightTight
                        width: parent.width
                        spacing: 2
                        Repeater {
                            model: editor.swatches
                            Button {
                                required property string modelData
                                Layout.fillWidth: true
                                Layout.minimumWidth: 24
                                Layout.preferredHeight: 28
                                hoverEnabled: true
                                Accessible.name: "Цвет "+modelData
                                onClicked: edit("color", modelData)
                                background: Rectangle {
                                    anchors.centerIn: parent; width: 24; height: 24; radius: 12
                                    color: modelData
                                    border.width: parent.visualFocus || String(activeLayer.color).toLowerCase()===modelData.toLowerCase() ? 3 : 1
                                    border.color: parent.hovered || parent.visualFocus ? "#d22357" : "#ba8d99"
                                }
                                contentItem: Item {}
                            }
                        }
                        StudioButton {
                            objectName: "openPalette"
                            kind: StudioButton.Minor
                            Layout.preferredWidth: 65
                            text: "Палитра"
                            onClicked: colorPicker.begin(activeLayer.color || "#391e2c")
                        }
                    }
                    PlacementCommands { width: parent.width; visible: mode===0 && !rightTight; spacing: panel.spacing }
                    RowLayout {
                        visible: mode === 1
                        width: parent.width
                        spacing: 6
                        Note {
                            text: Math.round(slide.zoom * 100) + "%"
                            Layout.preferredWidth: 49
                            font.bold: true
                        }
                        StudioSlider {
                            id: zoomControl
                            objectName: "zoom"
                            Layout.fillWidth: true
                            from: 1
                            to: 5
                            value: slide.zoom
                            onMoved: studio.background(value, slide.dx, slide.dy)
                        }
                        StudioButton {
                            text: "↺"
                            Accessible.name: "Сбросить положение фона"
                            onClicked: studio.background(1, 0, 0)
                        }
                    }
                    StudioCheck {
                        objectName: "seeOriginal"
                        motion: editor.motion
                        visible: mode===2 && !!sourcePhoto
                        width: parent.width
                        text: "Показать оригинал"
                        checked: editor.original
                        onClicked: editor.original=checked
                    }
                    RowLayout {
                        visible: mode === 2
                        width: parent.width
                        spacing: 5
                        StudioButton {
                            Layout.fillWidth: true
                            id: readControl
                            objectName: "readArea"
                            text: rightTight ? "Читать" : "Извлечь текст"
                            enabled: crop.width * slide.image.w >= 5 && crop.height * slide.image.h >= 5
                            onClicked: studio.area(crop, false, editor.original)
                        }
                        StudioButton {
                            Layout.fillWidth: true
                            objectName: "clean"
                            text: rightTight ? "Очистить" : "Очистить фон"
                            enabled: !editor.original && crop.width * slide.image.w >= 5 && crop.height * slide.image.h >= 5
                            onClicked: studio.area(crop, true)
                        }
                    }
                    Note {
                        visible: !rightTight
                        width: parent.width
                        wrapMode: Text.Wrap
                        font.pixelSize: 12
                        color: "#88475f"
                        text: mode === 2 ? (original ? "На оригинале можно распознать область. Для очистки вернитесь к копии." : "Обведите надпись или нажмите на рамку. Очистка создаст копию.") : mode === 1 ? "Увеличьте фон и перетащите его мышью." : activeLayer.hidden ? "Скрытый слой не виден на холсте и в PNG. Текст можно менять." : "Тяните текст мышью. Двойной клик открывает правку."
                    }
                }
            }
        }
    }
    Rectangle {
        id: mast
        objectName: "studioHeader"
        width: parent.width
        height: editor.topSize
        color: "#392433"
        clip: true
        readonly property bool minimal: editor.stealth && !previewing
        readonly property real split: Math.max(270,actions.x-30)
        Rectangle {
            visible: !mast.minimal
            width: mast.split
            height: parent.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#f6c4c8" }
                GradientStop { position: .42; color: "#fff5e6" }
                GradientStop { position: 1; color: "#ffe8de" }
            }
            Rectangle {
                height: 106; width: 44; rotation: 21
                anchors.verticalCenter: parent.verticalCenter
                x: parent.width-27
                color: "#ffe8de"
            }
            Rectangle {
                x: parent.width-1
                y: -14; width: 3; height: 88
                color: "#cda677"; rotation: 21
            }
            Image {
                anchors.left: parent.left; anchors.bottom: parent.bottom
                visible: !editor.compact
                width: 210; height: 98
                source: "RailPattern.svg"
                fillMode: Image.Tile
                sourceSize: Qt.size(83,117)
                opacity: .35
            }
            Image {
                id: clockFace
                x: -22; y: -10
                width: 79; height: 79
                sourceSize: Qt.size(200,200)
                source: "Dial.svg"
                rotation: (editor.leftOpen?18:0)+(editor.rightOpen?35:0)+(editor.bottomOpen?30:0)+(home.hovered?14:0)
                Behavior on rotation { enabled: editor.motion; NumberAnimation {duration:260; easing.type:Easing.OutCubic} }
            }
            Image {
                x: 1; width: 45; height: 45
                anchors.verticalCenter: parent.verticalCenter
                sourceSize: Qt.size(90,90); source: "crest.svg"
            }
            Image {
                visible: !editor.compact && nameLabelHead.implicitWidth+145<nameLabelHead.width
                anchors.right: parent.right; anchors.rightMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                width: 123; height: 36
                sourceSize: Qt.size(246,72)
                source: "flourish.svg"
                fillMode: Image.PreserveAspectFit
            }
        }
        Rectangle { width: parent.width; height: 1; color: "#cba275"; anchors.bottom: parent.bottom }
        RowLayout {
            id: nameCluster
            x: mast.minimal?10:65
            height: parent.height
            width: mast.split-x-9
            spacing: compact ? 8 : 14
            StudioButton {
                id: home
                text: "‹  Проекты"
                objectName: "home"
                kind: mast.minimal ? StudioButton.Header : StudioButton.Paper
                selected: !mast.minimal
                Layout.preferredHeight: mast.minimal?27:33
                Layout.preferredWidth: 95
                onClicked: studio.home()
            }
            Column {
                Layout.fillWidth: true
                spacing: 1
                Note {
                    visible: !mast.minimal
                    font.pixelSize: 9; font.letterSpacing: .95; font.bold: true
                    color: "#905169"
                    text: studio.dirty ? "TEAPOTGRID   ♦   АВТОСОХРАНЕНИЕ…"
                          : pos < 0 ? "TEAPOTGRID   ♦   ЧЕРНОВИК"
                          : studio.slideDirty ? "TEAPOTGRID   ♦   ЧЕРНОВЫЕ ПРАВКИ"
                          : "TEAPOTGRID   ♦   СЛАЙД СОХРАНЁН"
                }
                Note {
                    width: parent.width
                    id: nameLabelHead
                    objectName: "editorProjectTitle"
                    text: projectName
                    font.family: serif
                    font.bold: true
                    font.pixelSize: mast.minimal ? 16 : compact ? 15 : 17
                    color: mast.minimal?cream:"#621933"
                }
            }
        }
        Row {
            id: actions
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: compact ? 5 : 8
            readonly property int h: mast.minimal?28:34
            Row {
                visible: !previewing
                spacing: 3
                StudioButton {
                    objectName: "editorUndo"
                    kind: StudioButton.Header; text: "↶"
                    width: 33; height: actions.h
                    enabled: studio.undoable
                    Accessible.name: "Отменить действие"
                    ToolTip.visible: hovered; ToolTip.delay: 550
                    ToolTip.text: "Отменить · Ctrl+Z"
                    onClicked: studio.action("undo")
                }
                StudioButton {
                    objectName: "editorRedo"
                    kind: StudioButton.Header; text: "↷"
                    width: 33; height: actions.h
                    enabled: studio.redoable
                    Accessible.name: "Повторить действие"
                    ToolTip.visible: hovered; ToolTip.delay: 550
                    ToolTip.text: "Повторить · Ctrl+Shift+Z"
                    onClicked: studio.action("redo")
                }
            }
            Rectangle {
                visible: !previewing && !mast.minimal
                width: 1; height: actions.h-8; y: 4
                color: "#976575"
            }
            StudioButton {
                objectName: "stealthSwitch"
                visible: !previewing
                height: actions.h
                kind: StudioButton.Mode
                selected: editor.stealth
                text: editor.stealth?"Вернуть панели · F9":"Скрытный режим"
                ToolTip.visible: hovered; ToolTip.delay: 550
                ToolTip.text: "Редактирование без панелей · F9"
                onClicked: editor.toggleStealth()
            }
            StudioButton {
                kind: StudioButton.Header
                id: previewButton
                objectName: "editorPreview"
                text: previewing ? "В редактор" : (compact || editor.stealth ? "Просмотр" : "Предпросмотр")
                height: actions.h
                ToolTip.visible: hovered; ToolTip.delay: 550
                ToolTip.text: previewing ? "Назад · Esc" : "Чистый просмотр · F8"
                onClicked: togglePreview()
            }
            StudioButton {
                kind: StudioButton.Primary
                objectName: "exportAll"
                text: "Экспорт PNG  ↗"
                height: actions.h
                enabled: slides.length > 0
                ToolTip.visible: hovered && slides.length === 0
                ToolTip.text: "Сначала сохраните черновик как новый слайд"
                onClicked: { allImages=true; exportOptions.open() }
            }
        }
    }
    component PanelGrip: Button {
        required property int panelIndex
        required property int panelMode
        readonly property bool lateral: panelIndex < 2
        objectName: ["leftSwitch","rightSwitch","bottomSwitch"][panelIndex]
        width: lateral ? editor.gripDepth : 82
        height: lateral ? 92 : editor.gripDepth
        z: 20
        visible: editor.showHandles
        hoverEnabled: true
        padding: 0
        Accessible.name: (panelMode===2 ? "Свернуть до компактного вида · " : panelMode===1 ? "Скрыть панель · " : "Открыть панель · ")
                         + ["Материалы","Текст и фон","Слайды"][panelIndex]
        ToolTip.visible: hovered
        ToolTip.delay: 350
        ToolTip.text: Accessible.name + " · Ctrl+" + (panelIndex+1)
        onClicked: editor.togglePanel(panelIndex)
        background: Rectangle {
            objectName: "gripMark" + parent.panelIndex
            anchors.centerIn: parent
            width: parent.lateral ? (parent.hovered ? 7 : 4) : (parent.hovered ? 68 : 60)
            height: parent.lateral ? (parent.hovered ? 78 : 68) : (parent.hovered ? 7 : 4)
            radius: 4
            color: parent.down ? "#ffd6ad" : parent.panelMode===1 ? "#be778f" : "#b76782"
            opacity: parent.hovered || parent.visualFocus ? 1 : parent.panelMode===0 ? .50 : .90
            border.width: parent.visualFocus ? 1 : 0
            border.color: "#ffe0ad"
            Behavior on width { enabled: editor.motion; NumberAnimation { duration: 130 } }
            Behavior on height { enabled: editor.motion; NumberAnimation { duration: 130 } }
        }
        contentItem: Item {}
    }
    PanelGrip {
        panelIndex: 0; panelMode: leftMode
        x: editor.leftSize
        y: editor.topSize + Math.max(0,(editor.height-editor.topSize-editor.bottomSize-height)*.42)
    }
    PanelGrip {
        panelIndex: 1; panelMode: rightMode
        x: editor.width-editor.rightSize-width
        y: editor.topSize + Math.max(0,(editor.height-editor.topSize-editor.bottomSize-height)*.42)
    }
    PanelGrip {
        panelIndex: 2; panelMode: bottomMode
        anchors.horizontalCenter: parent.horizontalCenter
        y: editor.height-editor.bottomSize-height
    }
    Rectangle {
        id: storyPanel
        objectName: "storyboard"
        y: parent.height-editor.bottomSize
        visible: editor.bottomSize>0
        width: parent.width
        height: editor.bottomSize
        clip: true
        color: "#fff2e8"
        readonly property bool slim: editor.bottomMode===1
        readonly property bool narrow: width<820
        Rectangle { width: parent.width; height: 1; color: "#c69082" }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: storyPanel.narrow ? 6 : 12
            anchors.rightMargin: storyPanel.narrow ? 6 : 12
            anchors.topMargin: 7; anchors.bottomMargin: 7
            spacing: storyPanel.narrow ? 6 : 10
            Rectangle {
                id: slideIndex
                objectName: "slideIndexShell"
                Layout.preferredWidth: storyPanel.narrow ? 101 : storyPanel.slim ? 126 : 148
                Layout.fillHeight: true
                color: "#f7e0dd"
                border.color: "#e5bcb9"
                radius: 8
                Image {
                    source: "SlideRailMotif.svg"; fillMode: Image.Tile
                    anchors.fill: parent; anchors.margins: 2; opacity: .20
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: storyPanel.slim ? 5 : 8
                    spacing: 2
                    RowLayout {
                        visible: !storyPanel.slim
                        Layout.fillWidth: true
                        spacing: 2
                        Note {
                            objectName: "slidesTitle"
                            Layout.fillWidth: true
                            text: "Слайды"
                            color: wine; font.family: serif; font.pixelSize: 17; font.bold: true
                        }
                        Rectangle {
                            width: numberOfSlides.implicitWidth+12; height: 20; radius: 5
                            color: "#efcbcc"
                            Note {
                                id: numberOfSlides
                                anchors.centerIn: parent
                                text: String(slides.length)
                                font.bold: true; font.pixelSize: 11; color: wine
                                Accessible.name: "Сохранённых слайдов: " + slides.length
                            }
                        }
                    }
                    StudioButton {
                        objectName: "openUnsavedSlide"
                        Layout.fillWidth: true
                        Layout.preferredHeight: storyPanel.slim ? 26 : 27
                        kind: StudioButton.Minor
                        text: "Черновик"
                        selected: pos === -1
                        ToolTip.visible: hovered; ToolTip.delay: 450
                        ToolTip.text: "Вернуться к черновику, который ещё не добавлен в карусель"
                        onClicked: { studio.choose(-1); page.forceActiveFocus(Qt.OtherFocusReason) }
                    }
                    Note {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 14
                        visible: !storyPanel.slim
                        horizontalAlignment: Text.AlignHCenter
                        text: pos < 0 ? "Не входит в экспорт" :
                              studio.slideDirty ? "Есть несохранённые правки" : "Выбран слайд "+(pos+1)
                        color: "#774859"; font.pixelSize: 10
                    }
                }
            }
            Rectangle {
                id: slideLane
                objectName: "slideLane"
                Layout.fillWidth: true
                Layout.minimumWidth: 42
                Layout.fillHeight: true
                clip: true
                color: "#fcebea"
                border.color: "#e8c6c1"
                radius: 8
                Image {
                    id: railMotif
                    objectName: "slideLaneMotif"
                    anchors.fill: parent
                    anchors.margins: 2
                    source: "SlideRailMotif.svg"
                    fillMode: Image.Tile
                    opacity: .30
                }
                RowLayout {
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.leftMargin: 10; anchors.rightMargin: 10
                    anchors.top: parent.top; anchors.topMargin: 5
                    height: 13
                    visible: !storyPanel.slim
                    Note {
                        Layout.fillWidth: true
                        text: "ПОРЯДОК ЭКСПОРТА"
                        color: "#81495d"; font.bold: true; font.letterSpacing: .9; font.pixelSize: 9
                    }
                    Note {
                        visible: ribbon.canScroll && slideLane.width>260
                        text: "Прокрутка"
                        color: "#81495d"; font.pixelSize: 10
                    }
                }
                ListView {
                    id: ribbon
                    anchors.fill: parent
                    anchors.leftMargin: 7; anchors.rightMargin: 7
                    anchors.topMargin: storyPanel.slim ? 4 : 22
                    anchors.bottomMargin: ribbon.canScroll ? 10 : 5
                    orientation: ListView.Horizontal
                    boundsBehavior: Flickable.StopAtBounds
                    spacing: 8
                    // A copied QVariantList resets the viewport on each edit.
                    // Keep delegates by slot and bind only their displayed data.
                    objectName: "storyStrip"
                    model: slides.length
                    currentIndex: pos
                    clip: true
                    readonly property bool canScroll: count>0 && contentWidth > width+1
                    function revealSelection() {
                        if (visible && width > 0 && currentIndex >= 0 && currentIndex < count && !moving && ribbonFrom<0)
                            positionViewAtIndex(currentIndex,ListView.Contain)
                    }
                    onCurrentIndexChanged: Qt.callLater(revealSelection)
                    onCountChanged: Qt.callLater(revealSelection)
                    onWidthChanged: Qt.callLater(revealSelection)
                    onVisibleChanged: Qt.callLater(revealSelection)
                    WheelHandler {
                        target: null
                        onWheel: event => {
                            const delta = event.pixelDelta.x || event.pixelDelta.y ||
                                          (event.angleDelta.x || event.angleDelta.y) / 120 * (compact?80:94)
                            if (delta && ribbon.canScroll && ribbonFrom<0) {
                                ribbon.cancelFlick()
                                ribbon.contentX = Math.max(ribbon.originX, Math.min(ribbon.originX + ribbon.contentWidth - ribbon.width, ribbon.contentX - delta))
                                event.accepted=true
                            }
                        }
                    }
                    ScrollBar.horizontal: ScrollBar {
                        objectName: "slideScrollBar"
                        parent: slideLane
                        x: 9
                        y: slideLane.height-height-3
                        width: slideLane.width-18
                        policy: ribbon.canScroll ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                        height: 5
                        padding: 0
                        background: Rectangle { radius: 3; color: "#eac9cb" }
                        contentItem: Rectangle {
                            implicitWidth: 25; implicitHeight: 5
                            radius: 3; color: parent.pressed ? "#a04060" : "#b9667c"
                        }
                    }
                    delegate: Rectangle {
                        id: tile
                        objectName: "ribbonTile" + index
                        required property int index
                        readonly property var entry: slides[index] || ({image:{},zoom:1,dx:0,dy:0,layers:[]})
                        width: storyPanel.slim ? 61 : compact ? 72 : 86
                        height: ribbon.height - 2
                        radius: 6
                        border.width: index===pos || index===ribbonTo ? 3 : 1
                        border.color: index === ribbonTo || index === pos ? berry : line
                        color: index === ribbonTo ? "#edafbd" : index===pos ? "#ffe2e5" : "#f1ded8"
                        opacity: index===ribbonFrom ? .55 : 1
                        Behavior on color {enabled: editor.motion;ColorAnimation { duration: 105 }}
                        Behavior on opacity {enabled: editor.motion;NumberAnimation {duration: 110}}
                        Item {
                            anchors.fill: parent
                            anchors.margins: 4
                            clip: true
                            Item {
                                id: previewPage
                                readonly property real r: Math.max(.01, (tile.entry.image.h || 1) / (tile.entry.image.w || 1))
                                height: Math.min(parent.height, parent.width * r)
                                width: height / r
                                anchors.centerIn: parent
                                clip: true
                                Image {
                                    width: parent.width * tile.entry.zoom
                                    height: parent.height * tile.entry.zoom
                                    x: (parent.width-width)/2 + tile.entry.dx * parent.width
                                    y: (parent.height-height)/2 + tile.entry.dy * parent.height
                                    source: thumb(tile.entry.image)
                                    sourceSize.width: 160
                                    asynchronous: true
                                    cache: false
                                }
                                TypePreview {
                                    anchors.fill: parent
                                    visible: tile.entry.layers.some(l => !l.hidden && String(l.text || "").trim() !== "")
                                    layers: tile.entry.layers
                                }
                            }
                        }
                        Rectangle {
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            height: 21
                            width: Math.max(26,numberLabel.implicitWidth+9)
                            color: index === pos ? berry : wine
                            radius: 4
                            Note {
                                anchors.centerIn: parent
                                id: numberLabel
                                text: String(tile.index+1).padStart(2,"0")
                                font.bold: true
                                color: cream
                                font.pixelSize: 12
                            }
                        }
                        Rectangle {
                            visible: !!(doc.working && doc.working[tile.entry.slideId])
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.margins: 5
                            width: 9
                            height: 9
                            radius: 5
                            border.color: "#713144"
                            color: "#ffc568"
                            Accessible.name: "Черновые правки не входят в экспорт"
                        }
                        MouseArea {
                            anchors.fill: parent
                            objectName: "slide" + tile.index
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                studio.choose(tile.index)
                                page.forceActiveFocus(Qt.OtherFocusReason)
                            }
                        }
                        Rectangle {
                            id: handle
                            objectName: "ribbonHandle" + tile.index
                            visible: !previewing && slides.length > 1
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 3
                            width: 20
                            height: 20
                            radius: 4
                            color: gripHover.hovered || reorderDrag.active ? "#ffced7" : "#fff3e9"
                            border.color: "#b77988"
                            Note {
                                anchors.centerIn: parent
                                text: "⠿"
                                font.pixelSize: 15
                                color: wine
                            }
                            HoverHandler { id: gripHover; cursorShape: Qt.OpenHandCursor }
                            DragHandler {
                                id: reorderDrag
                                target: null
                                xAxis.enabled: true
                                yAxis.enabled: false
                                onActiveChanged: {
                                    if (active) {
                                        ribbonFrom = tile.index
                                        ribbonTo = tile.index
                                    } else {
                                        const from = ribbonFrom
                                        const to = ribbonTo
                                        ribbonFrom = -1
                                        ribbonTo = -1
                                        if (from >= 0 && to >= 0 && from !== to)
                                            studio.reorderSlide(from,to)
                                    }
                                }
                                onActiveTranslationChanged: {
                                    if (active && ribbonFrom >= 0) {
                                        const pitch = tile.width + ribbon.spacing
                                        ribbonTo = Math.max(0, Math.min(slides.length - 1, ribbonFrom + Math.round(activeTranslation.x / pitch)))
                                    }
                                }
                            }
                        }
                    }
                }
                Row {
                    id: slideEmptyHint
                    objectName: "slideEmptyHint"
                    anchors.centerIn: ribbon
                    width: Math.min(290, ribbon.width-16)
                    visible: ribbon.count===0 && width>25
                    spacing: 9
                    Image {
                        width: storyPanel.slim ? 21 : 29
                        height: width
                        anchors.verticalCenter: parent.verticalCenter
                        source: "stack.svg"
                        opacity: .8
                    }
                    Column {
                        width: Math.max(0,parent.width - (storyPanel.slim ? 30 : 38))
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Note {
                            text: "Пока нет слайдов"
                            width: parent.width
                            color: wine; font.bold: true; font.pixelSize: storyPanel.slim ? 11 : 13
                        }
                        Note {
                            text: "Сохрани холст как первый слайд"
                            visible: !storyPanel.slim
                            width: parent.width
                            color: "#865367"; font.pixelSize: 11
                        }
                    }
                }
            }
            Item {
                id: slidePartition
                objectName: "slidePartition"
                Layout.preferredWidth: 9
                Layout.fillHeight: true
                Rectangle {
                    anchors.centerIn: parent
                    width: 1; height: parent.height-7
                    color: "#c28b93"
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 6; height: 6; rotation: 45; radius: 1
                    color: "#b86f83"; border.color: "#fff0e7"
                }
            }
            ColumnLayout {
                id: slideActions
                objectName: "slideActions"
                Layout.preferredWidth: storyPanel.narrow ? 216 : 276
                Layout.maximumWidth: Layout.preferredWidth
                Layout.minimumWidth: Layout.preferredWidth
                Layout.fillWidth: false
                Layout.alignment: Qt.AlignVCenter
                spacing: 4
                Note {
                    visible: !storyPanel.slim
                    Layout.fillWidth: true
                    Layout.preferredHeight: 13
                    text: "СОХРАНЕНИЕ"
                    color: "#81495d"; font.bold: true; font.letterSpacing: .9; font.pixelSize: 9
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    StudioButton {
                        objectName: "overwriteSlide"
                        text: storyPanel.narrow || storyPanel.slim ? "Обновить" : "Обновить слайд"
                        Layout.fillWidth: true; Layout.minimumWidth: 76
                        Layout.preferredHeight: 31
                        enabled: pos >= 0 && studio.slideDirty && studio.busy === ""
                        ToolTip.visible: hovered; ToolTip.delay: 450
                        ToolTip.text: "Сохранить правки в выбранном слайде, не меняя порядок"
                        onClicked: studio.saveSlide(false)
                    }
                    StudioButton {
                        objectName: "saveNewSlide"
                        text: storyPanel.narrow || storyPanel.slim ? "Новый слайд" : "Сохранить как новый"
                        Layout.fillWidth: true; Layout.minimumWidth: 109
                        Layout.preferredHeight: 31
                        kind: StudioButton.Primary
                        enabled: studio.busy === ""
                        ToolTip.visible: hovered; ToolTip.delay: 450
                        ToolTip.text: "Добавить снимок холста в конец карусели"
                        onClicked: studio.saveSlide(true)
                    }
                    StudioButton {
                        visible: storyPanel.slim
                        text: "×"
                        objectName: storyPanel.slim ? "removeSlide" : ""
                        Accessible.name: "Удалить слайд"
                        ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                        enabled: pos >= 0
                        Layout.preferredWidth: 28; Layout.preferredHeight: 31
                        onClicked: removeDialog.open()
                    }
                }
                RowLayout {
                    visible: !storyPanel.slim
                    Layout.fillWidth: true
                    spacing: 4
                    Note {
                        text: "Порядок"
                        font.pixelSize: 10; color: "#81495d"
                        visible: !storyPanel.narrow
                    }
                    StudioButton {
                        text: "‹"; kind: StudioButton.Minor
                        Layout.preferredWidth: 28; Layout.preferredHeight: 26
                        objectName: "moveSlideLeft"
                        Accessible.name: "Переместить слайд левее"
                        ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                        enabled: pos > 0
                        onClicked: studio.action("shift", -1)
                    }
                    StudioButton {
                        text: "›"; kind: StudioButton.Minor
                        Layout.preferredWidth: 28; Layout.preferredHeight: 26
                        objectName: "moveSlideRight"
                        Accessible.name: "Переместить слайд правее"
                        ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                        enabled: pos >= 0 && pos + 1 < slides.length
                        onClicked: studio.action("shift", 1)
                    }
                    Item { Layout.fillWidth: true }
                    StudioButton {
                        text: storyPanel.narrow ? "Из фото" : "Черновик из фото"
                        objectName: "chooseImportedDraft"
                        kind: StudioButton.Minor; Layout.preferredHeight: 26
                        visible: (doc.importDrafts || []).length > 1
                        onClicked: importDraftMenu.open()
                    }
                    StudioButton {
                        text: "×"; kind: StudioButton.Minor
                        objectName: !storyPanel.slim ? "removeSlide" : ""
                        Accessible.name: "Удалить слайд"
                        ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                        enabled: pos >= 0
                        Layout.preferredWidth: 28; Layout.preferredHeight: 26
                        onClicked: removeDialog.open()
                    }
                }
            }
            Dialog {
                id: importDraftMenu
                parent: Overlay.overlay
                anchors.centerIn: parent
                width: Math.min(420,editor.width-32)
                title: "Заменить черновик фотографией"
                modal: true
                standardButtons: Dialog.Cancel
                background: Rectangle { color: cream; border.color: berry; radius: 8 }
                contentItem: ColumnLayout {
                    Note {
                        Layout.fillWidth: true
                        text: "Сохранённые слайды не изменятся. Чтобы не потерять прежний черновик, сначала сохраните его как новый."
                        wrapMode: Text.Wrap
                    }
                    ListView {
                        clip: true
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(246, count*40)
                        spacing: 4
                        model: doc.importDrafts || []
                        ScrollBar.vertical: ScrollBar {}
                        delegate: StudioButton {
                            required property int index
                            required property var modelData
                            width: ListView.view.width-12
                            text: modelData.image.name || "Фото "+(index+1)
                            onClicked: { studio.action("useImportDraft",index); importDraftMenu.close() }
                        }
                    }
                }
            }
            Dialog {
                id: removeDialog
                parent: Overlay.overlay
                anchors.centerIn: parent
                title: "Удалить выбранный слайд?"
                modal: true
                standardButtons: Dialog.Yes | Dialog.No
                onAccepted: studio.action("delete")
            }
        }
    }
}

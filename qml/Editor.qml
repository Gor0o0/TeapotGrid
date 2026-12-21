import QtQuick
import QtQuick.Window
import QtCore as Core
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Native
import Teapot 1.0
import "NightPalette.js" as Night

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
    function restoreNavigationFocus() { page.forceActiveFocus(Qt.OtherFocusReason) }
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
    property bool captionDetached: false
    function floatCaption() {
        if (captionDetached) return
        if (!captionWindow.positioned) {
            const screenPoint = dockedCaption.mapToGlobal(
                Math.max(0, dockedCaption.width - captionWindow.width), 0)
            const right = win.x + win.width
            const bottom = win.y + win.height
            captionWindow.x = Math.round(Math.max(win.x, Math.min(right - captionWindow.width, screenPoint.x)))
            captionWindow.y = Math.round(Math.max(win.y, Math.min(bottom - captionWindow.height, screenPoint.y)))
            captionWindow.positioned = true
        }
        captionDetached = true
        Qt.callLater(() => {
            if (captionWindow.visible) {
                captionWindow.requestActivate()
                input.forceActiveFocus(Qt.ShortcutFocusReason)
            }
        })
    }
    function dockCaption() {
        if (!captionDetached) return
        captionDetached = false
        if (!stealth && !previewing) {
            mode = 0
            if (!rightOpen) rightMode = 2
            win.requestActivate()
            Qt.callLater(() => {
                if (input.visible) input.forceActiveFocus(Qt.ShortcutFocusReason)
            })
        }
    }
    function toggleEditorFocusMode() {
        const floatingWasActive = captionWindow.active
        toggleStealth()
        if (floatingWasActive && stealth) win.requestActivate()
    }
    Shortcut {
        sequence: "F9"
        context: Qt.ApplicationShortcut
        enabled: editor.visible && editor.canvasShortcuts && !editor.previewing
        onActivated: editor.toggleEditorFocusMode()
    }
    Shortcut { sequence:"Ctrl+1"; enabled:editor.canvasShortcuts && !previewing && !stealth; onActivated:editor.togglePanel(0) }
    Shortcut { sequence:"Ctrl+2"; enabled:editor.canvasShortcuts && !previewing && !stealth; onActivated:editor.togglePanel(1) }
    Shortcut { sequence:"Ctrl+3"; enabled:editor.canvasShortcuts && !previewing && !stealth; onActivated:editor.togglePanel(2) }
    property bool compact: width < 1120
    readonly property bool canvasShortcuts: studio.busy === "" && !win.importing && !win.projectTransitionActive &&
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
    readonly property bool nativeExportDialogOpen: folder.visible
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
        return item.name || (qsTr("Фон ") + (i + 1))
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
            if (mode === 0 && captionDetached) {
                if (stealth) stealth = false
                captionWindow.requestActivate()
                focusInspector(input, false)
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
    property string projectName: (doc.name || "") + (doc.done ? qsTr("  •  Завершён") : "")
    property int mode: 0
    property bool original: false
    readonly property var sourcePhoto: bg.find(item => item.file === slide.image.original)
    readonly property var inspected: mode===2 && original && sourcePhoto ? sourcePhoto : slide.image
    readonly property bool groupSelected: studio.selection.length > 1
    function editText() {
        mode = 0
        if (captionDetached) {
            if (stealth) stealth = false
            captionWindow.requestActivate()
        } else {
            showInspector()
        }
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
        title: qsTr("Куда экспортировать PNG")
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
        background: Rectangle { color: Night.color((typeof win !== "undefined" && win.night === true), "#fff5ed", "surface"); border.color: Night.color((typeof win !== "undefined" && win.night === true), "#bd788d", "edge"); radius: 8 }
        contentItem: ColumnLayout {
            spacing: 10
            Note {
                Layout.fillWidth: true
                text: qsTr("Экспорт PNG")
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
                    text: qsTr("Выбранный слайд")
                    enabled: pos >= 0
                    objectName: "exportOnlyTab"
                    hot: !allImages
                    onClicked: allImages = false
                }
                Tag {
                    Layout.fillWidth: true
                    text: qsTr("Вся карусель")
                    objectName: "exportAllTab"
                    hot: allImages
                    onClicked: allImages = true
                }
            }
            Note {
                Layout.fillWidth: true
                objectName: "exportSummary"
                text: allImages ? (qsTr("Сохранённых слайдов: ") + slides.length + qsTr(". Порядок как в ленте.")) :
                                  (pos < 0 ? qsTr("Выберите сохранённый слайд") : qsTr("Сохранённый слайд ") + (pos+1) + " · " + slides[pos].image.w + " × " + slides[pos].image.h + " px")
                wrapMode: Text.Wrap
                color: Night.color((typeof win !== "undefined" && win.night === true), "#693749", "ink")
            }
            Note {
                Layout.fillWidth: true
                text: studio.editedSlides > 0
                      ? qsTr("Экспорт включает только сохранённые версии. Чтобы включить черновые правки, обновите слайды.")
                      : qsTr("Нумерованные PNG в исходном разрешении. Будет создана отдельная папка.")
                wrapMode: Text.Wrap
                font.pixelSize: 12
                color: Night.color((typeof win !== "undefined" && win.night === true), "#80586a", "ink")
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Tag { text: qsTr("Отмена"); onClicked: exportOptions.close() }
                Tag {
                    hot: true
                    text: qsTr("Выбрать папку")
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
        background: Rectangle { color: Night.color((typeof win !== "undefined" && win.night === true), "#fff5ed", "surface"); border.color: Night.color((typeof win !== "undefined" && win.night === true), "#bd788d", "edge"); radius: 8 }
        contentItem: ColumnLayout {
            spacing: 10
            Note {
                Layout.fillWidth: true
                text: qsTr("Не удалось экспортировать")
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
                text: qsTr("Проект не изменён. Папка с результатом не создана.")
                wrapMode: Text.Wrap
                color: Night.color((typeof win !== "undefined" && win.night === true), "#80586a", "ink")
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: line }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Tag { objectName: "exportErrorClose"; text: qsTr("К редактору"); onClicked: exportError.close() }
                Tag {
                    objectName: "exportRetry"
                    hot: true
                    text: qsTr("Повторить")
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
        background: Rectangle { color: Night.color((typeof win !== "undefined" && win.night === true), "#fff5ed", "surface"); border.color: Night.color((typeof win !== "undefined" && win.night === true), "#bd788d", "edge"); radius: 8 }
        contentItem: ColumnLayout {
            spacing: 12
            Note {
                Layout.fillWidth: true
                objectName: "exportDoneCount"
                text: qsTr("Сохранено PNG: ") + lastExportCount
                font.family: serif
                font.pixelSize: 24
                font.bold: true
                color: wine
            }
            Note {
                Layout.fillWidth: true
                text: (decodeURIComponent(String(lastExportFolder)).split("/").filter(Boolean).pop() || "")
                color: Night.color((typeof win !== "undefined" && win.night === true), "#80586a", "ink")
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: line }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Tag { objectName: "closeExportDone"; text: qsTr("Готово"); onClicked: exportDone.close() }
                Tag {
                    text: qsTr("Открыть папку")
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
        background: Rectangle { color: Night.color((typeof win !== "undefined" && win.night === true), "#fff5ed", "surface"); border.color: Night.color((typeof win !== "undefined" && win.night === true), "#bd788d", "edge"); radius: 8 }
        contentItem: ColumnLayout {
            spacing: 10
            Note {
                Layout.fillWidth: true
                text: qsTr("Распознанный текст")
                font.family: serif
                font.pixelSize: 24
                font.bold: true
                color: wine
            }
            Note {
                Layout.fillWidth: true
                text: qsTr("Можно поправить ошибки. Текст появится в материалах, слайд не изменится.")
                wrapMode: Text.Wrap
                color: Night.color((typeof win !== "undefined" && win.night === true), "#80586a", "ink")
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
                    background: Rectangle { color: Night.color((typeof win !== "undefined" && win.night === true), "#fffdf9", "surface"); radius: 5; border.color: line }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Tag {
                    text: qsTr("Отмена")
                    objectName: "discardOcr"
                    onClicked: ocrReview.close()
                }
                Tag {
                    hot: true
                    text: qsTr("В материалы")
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
            color: !command.enabled ? Night.color((typeof win !== "undefined" && win.night === true), "#a08891", "ink") : command.destructive ? Night.color((typeof win !== "undefined" && win.night === true), "#a8274c", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#583046", "ink")
            font.pixelSize: 12
            opacity: command.enabled ? 1 : .71
        }
        background: Rectangle {
            radius: 4
            color: command.hovered || command.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#f5dce2", "surface") : "transparent"
            border.color: command.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#ac4968", "edge") : "transparent"
        }
    }
    component PlacementCommands: Column {
        spacing: 9
        Row {
            width: parent.width
            spacing: 8
            Note {
                text: qsTr("Размер  ") + activeLayer.size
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
        StudioSection {  width: parent.width; text: qsTr("РАЗМЕЩЕНИЕ") }
        RowLayout {
            width: parent.width
            Note { text: qsTr("Ширина текста"); color: wine; Layout.fillWidth: true }
            TextField {
                id: widthInput
                objectName: "layerWidthNumber"
                Layout.preferredWidth: 79
                Layout.preferredHeight: 31
                color: wine
                leftPadding: 8; rightPadding: 22
                validator: IntValidator { bottom: 2; top: 100 }
                selectByMouse: false
                Accessible.name: qsTr("Ширина текста в процентах")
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
                background: Rectangle { radius: 6; color: Night.color((typeof win !== "undefined" && win.night === true), "#fffaf6", "surface"); border.color: widthInput.activeFocus ? berry : line }
                Note {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    width: 16; height: parent.height
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#86566a", "ink"); text: "%"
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
                ToolTip.text: qsTr("Введите 2–100 или потяните влево/вправо")
            }
        }
        Row {
            width: parent.width
            spacing: 7
            StudioButton {
                text: qsTr("Найти место")
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Подбирает читаемое место на фоне, не меняя текст, стиль или фон")
                width: (parent.width - parent.spacing) / 2
                enabled: !!activeLayer.text && !activeLayer.hidden
                onClicked: studio.action("auto")
            }
            StudioButton {
                objectName: "placeCenter"
                text: qsTr("По центру")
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
            radius: 9; color: Night.color((typeof win !== "undefined" && win.night === true), "#fff8f1", "surface"); border.color: Night.color((typeof win !== "undefined" && win.night === true), "#b8798a", "edge")
            Rectangle { x: 17; width: parent.width-34; height: 3; radius: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#a63e61", "surface") }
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
                    Accessible.name: qsTr("Закрыть")
                    onClicked: sheet.close()
                }
            }
        }
    }
    function layerContext(index, item, at) {
        layerTools.openFor(item, index, at)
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
        background: Rectangle { radius: 8; color: Night.color((typeof win !== "undefined" && win.night === true), "#fffaf4", "surface"); border.color: Night.color((typeof win !== "undefined" && win.night === true), "#c78a9c", "edge") }
        contentItem: Column {
            id: layerBrowser
            objectName: "expandedLayerBrowser"
            spacing: 7
            RowLayout {
                width: parent.width
                Note {
                    Layout.fillWidth: true; height: 28
                    text: qsTr("Слои · ") + slide.layers.length
                    font.family: serif; font.bold: true; font.pixelSize: 17; color: wine
                }
                StudioButton {
                    kind: StudioButton.Minor
                    Layout.preferredWidth: 29; Layout.preferredHeight: 28
                    objectName: "closeLayerBrowser"; text: "×"; Accessible.name: qsTr("Закрыть список слоёв")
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
                onContext: (i,item,at) => editor.layerContext(i,item,at)
            }
            Note {
                width: parent.width; height: 15
                text: qsTr("Верхний слой спереди  ·  Shift + клик для группы")
                font.pixelSize: 10; color: Night.color((typeof win !== "undefined" && win.night === true), "#775362", "ink")
                elide: Text.ElideRight
            }
        }
    }
    Popup {
        id: layerTools
        objectName: "layerCommandsMenu"
        parent: Overlay.overlay
        z: expandedLayers.z + 1
        property Item origin
        property point at
        property bool bulk: true
        function openFor(item, index, localPoint) {
            origin = item
            at = item.mapToItem(parent, localPoint.x, localPoint.y)
            bulk = index < 0
            if (!bulk) studio.select(index)
            open()
        }
        padding: 8
        width: Math.min(232, parent.width - 16)
        height: layerMenuBody.implicitHeight+2*padding
        x: Math.max(8, Math.min(parent.width-width-8,
                     at.x + width + 5 <= parent.width-8 ? at.x+5 : at.x-width-5))
        y: Math.max(8, Math.min(parent.height-height-8,
                     at.y + height + 5 <= parent.height-8 ? at.y+5 : at.y-height-5))
        modal: true; dim: false; focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        onClosed: if (origin && origin.visible) origin.forceActiveFocus(Qt.PopupFocusReason)
        background: Rectangle { radius: 7; color: Night.color((typeof win !== "undefined" && win.night === true), "#fffaf4", "surface"); border.color: Night.color((typeof win !== "undefined" && win.night === true), "#c78a9c", "edge") }
        contentItem: Column {
            id: layerMenuBody
            spacing: 2
            Column {
                objectName: "bulkLayerCommands"
                width: parent.width
                visible: layerTools.bulk
                spacing: 2
                Note {
                    width: parent.width; height: 20; leftPadding: 8
                    text: qsTr("ВСЕ СЛОИ"); font.bold: true; font.pixelSize: 10; font.letterSpacing: .7
                    color: win.skin("#87586b", "ink")
                }
                LayerAction {
                    objectName: "hideAllLayers"; text: qsTr("Скрыть все слои")
                    enabled: slide.layers.some(layer => !layer.hidden)
                    onClicked: { layerTools.close(); studio.setAllLayersHidden(true) }
                }
                LayerAction {
                    objectName: "showAllLayers"; text: qsTr("Показать все слои")
                    enabled: slide.layers.some(layer => !!layer.hidden)
                    onClicked: { layerTools.close(); studio.setAllLayersHidden(false) }
                }
                LayerAction {
                    objectName: "selectAllLayers"; text: qsTr("Выбрать все видимые слои")
                    enabled: slide.layers.some(layer => !layer.hidden && String(layer.text || "").trim() !== "")
                    onClicked: { layerTools.close(); studio.selectVisibleLayers() }
                }
                Rectangle { width: parent.width; height: 1; color: win.skin("#ecd4cf", "surface") }
                LayerAction {
                    objectName: "copyLayerGroup"; text: qsTr("Копировать выбранные")
                    enabled: editor.groupSelected
                    onClicked: editor.transferLayers("copy")
                }
                LayerAction {
                    objectName: "cutLayerGroup"; text: qsTr("Вырезать выбранные")
                    enabled: editor.groupSelected
                    onClicked: editor.transferLayers("cut")
                }
                LayerAction {
                    objectName: "pasteLayers"; text: qsTr("Вставить слои")
                    enabled: studio.canPaste
                    onClicked: editor.transferLayers("paste")
                }
            }
            Column {
                objectName: "compactLayerCommands"
                visible: !layerTools.bulk
                width: parent.width
                spacing: 2
                Note {
                    width: parent.width; height: 20; leftPadding: 8
                    text: qsTr("СЛОЙ"); font.bold: true; font.pixelSize: 10; font.letterSpacing: .7
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#87586b", "ink")
                }
                Row {
                    width: parent.width; spacing: 4
                    LayerAction {
                        objectName: "layerForward"; width: (parent.width-4)/2
                        text: qsTr("↑  Выше"); enabled: studio.selected < slide.layers.length-1
                        onClicked: { layerTools.close(); studio.action("shiftLayer",1) }
                    }
                    LayerAction {
                        objectName: "layerBackward"; width: (parent.width-4)/2
                        text: qsTr("↓  Ниже"); enabled: studio.selected > 0
                        onClicked: { layerTools.close(); studio.action("shiftLayer",-1) }
                    }
                }
                LayerAction {
                    objectName: "layerDuplicate"; text: qsTr("Дублировать слой")
                    enabled: slide.layers.length>0
                    onClicked: { layerTools.close(); studio.action("duplicateLayer") }
                }
                LayerAction {
                    objectName: "layerHide"; text: activeLayer.hidden ? qsTr("Показать слой") : qsTr("Скрыть слой")
                    enabled: slide.layers.length>0
                    onClicked: { layerTools.close(); studio.action("toggleLayer") }
                }
                Rectangle { width: parent.width; height: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#ecd4cf", "surface") }
                Note {
                    width: parent.width; height: 20; leftPadding: 8
                    text: qsTr("ПЕРЕНОС"); font.bold: true; font.pixelSize: 10; font.letterSpacing: .7
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#87586b", "ink")
                }
                LayerAction { objectName: "cutLayers"; text: qsTr("Вырезать"); enabled: !!activeLayer.text; onClicked: editor.transferLayers("cut") }
                LayerAction { objectName: "copyLayers"; text: qsTr("Копировать"); enabled: !!activeLayer.text; onClicked: editor.transferLayers("copy") }
                LayerAction {
                    objectName: "compactSaveText"; text: qsTr("В заготовки")
                    enabled: !!String(activeLayer.text || "").trim()
                    onClicked: { studio.action("saveText"); layerTools.close() }
                }
                Rectangle { width: parent.width; height: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#ecd4cf", "surface") }
                LayerAction {
                    objectName: "removeLayer"; text: qsTr("Удалить слой"); destructive: true
                    enabled: slide.layers.length>1
                    onClicked: { studio.action("remove"); layerTools.close() }
                }
            }
        }
    }
    InspectorFlyout {
        id: placementTools
        heading: qsTr("Размер и положение")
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
        motion: editor.motion
        id: fontPicker
        activeFont: activeLayer.fontId || (activeLayer.serif ? "builtin-serif" : "builtin-sans")
        onBuiltInChosen: function(useSerif) {
            studio.splitHistory()
            studio.apply({ fontId: "", serif: useSerif })
        }
    }
    RewriteDialog {
        id: ai
        parent: Overlay.overlay
        sameLayer: ai.layerIndex >= 0 && studio.selected === ai.layerIndex && win.pos === ai.slideIndex
            && String(win.activeLayer.text || "") === ai.original
        onApplyText: function(text) {
            if (!ai.sameLayer) return
            editor.edit("text", text)
            editor.sync()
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

    Window {
        id: captionWindow
        objectName: "floatingCaptionWindow"
        property bool positioned: false
        transientParent: win
        flags: Qt.Tool | Qt.WindowTitleHint | Qt.WindowCloseButtonHint | Qt.WindowSystemMenuHint
        title: qsTr("Содержание слоя")
        width: 406; height: 296
        minimumWidth: 250; minimumHeight: 180
        color: wine
        visible: editor.visible && editor.captionDetached && !editor.stealth && !editor.previewing
        onClosing: event => {
            event.accepted = false
            editor.dockCaption()
        }
        FocusScope {
            anchors.fill: parent
            Rectangle {
                anchors.fill: parent
                color: win.skin("#fff4ed", "surface")
                border.color: win.skin("#ce8799", "edge")
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 11
                    spacing: 7
                    RowLayout {
                        Layout.fillWidth: true
                        Note {
                            Layout.fillWidth: true
                            text: qsTr("СОДЕРЖАНИЕ")
                            font.bold: true; font.letterSpacing: .9; font.pixelSize: 11
                            color: win.skin("#74354e", "ink")
                        }
                        StudioButton {
                            objectName: "dockCaption"
                            kind: StudioButton.Minor
                            text: qsTr("Вернуть в панель")
                            onClicked: editor.dockCaption()
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 1
                        color: win.skin("#dfbeb7", "edge")
                    }
                    Item { id: floatingCaptionBody; Layout.fillWidth: true; Layout.fillHeight: true }
                }
            }
        }
    }
    Flickable {
        id: captionScroll
        objectName: "captionViewport"
        parent: editor.captionDetached ? floatingCaptionBody : dockedCaption
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: input.height
        function keepCaretInView() {
            if (!input.activeFocus) return
            const caret = input.cursorRectangle
            if (caret.y < contentY + 3)
                contentY = Math.max(0, caret.y - 3)
            else if (caret.y + caret.height > contentY + height - 3)
                contentY = Math.min(Math.max(0, contentHeight - height),
                                    caret.y + caret.height - height + 3)
        }
        Rectangle {
            parent: captionScroll
            visible: editor.captionDetached
            anchors.fill: parent
            z: -1
            radius: 5
            color: win.skin("#fffdfb", "surface")
            border.width: input.activeFocus ? 2 : 1
            border.color: input.activeFocus ? win.skin("#aa254e", "edge") : line
        }
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { objectName: "captionVerticalScroll"; policy: ScrollBar.AsNeeded }
        TextArea {
            id: input
            width: captionScroll.width
            height: Math.max(captionScroll.height, Math.ceil(contentHeight + topPadding + bottomPadding))
            onCursorRectangleChanged: captionScroll.keepCaretInView()
            rightPadding: 16
            objectName: "caption"
            placeholderText: qsTr("Пишите здесь — текст появится на слайде")
            Accessible.name: qsTr("Изменить текст активного слоя")
            wrapMode: TextEdit.Wrap
            selectByMouse: true
            font.pixelSize: 16
            color: wine
            Keys.onPressed: event => {
                if (!editor.canvasShortcuts || input.inputMethodComposing) return
                if (event.key === Qt.Key_F9 && event.modifiers === Qt.NoModifier) {
                    editor.toggleEditorFocusMode()
                    event.accepted = true
                    return
                }
                if ((event.key === Qt.Key_Tab && event.modifiers === Qt.NoModifier) ||
                    event.key === Qt.Key_Backtab ||
                    (event.key === Qt.Key_Tab && event.modifiers === Qt.ShiftModifier)) {
                    const forward = event.key === Qt.Key_Tab && event.modifiers === Qt.NoModifier
                    const next = input.nextItemInFocusChain(forward)
                    if (next && next !== input) next.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason)
                    event.accepted = true
                    return
                }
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
            background: null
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
            color: Night.color((typeof win !== "undefined" && win.night === true), "#fff6ee", "surface")
            border.color: Night.color((typeof win !== "undefined" && win.night === true), "#e5bfc3", "edge")
            ColumnLayout {
                anchors.right: parent.right
                anchors.rightMargin: 15
                width: Math.max(0, leftPane.width-(leftTight ? 18 : 30))
                y: 15; height: parent.height-30
                spacing: leftTight ? 7 : 13
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle { width: 9; height: 9; rotation:45; color: berry; border.color: Night.color((typeof win !== "undefined" && win.night === true), "#ad7d5a", "edge") }
                    Note {
                        Layout.fillWidth: true
                        text: qsTr("Материалы")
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
                    text: texts ? qsTr("Добавьте текст отдельным слоем или замените выделенный.") :
                                  qsTr("Выберите фон. Текст и его положение не изменятся.")
                    font.pixelSize: 12
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#7a4d5e", "ink")
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    StudioButton {
                        Layout.fillWidth: true
                        objectName: "backgroundMaterials"
                        text: leftTight ? qsTr("Фоны") : qsTr("Фоны  ") + bg.length
                        selected: !texts
                        onClicked: texts = false
                    }
                    StudioButton {
                        Layout.fillWidth: true
                        objectName: "textMaterials"
                        text: leftTight ? qsTr("Текст") : qsTr("Тексты  ") + drafts.length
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
                        placeholderText: texts ? qsTr("Найти текст…") : qsTr("Найти фон…")
                        font.pixelSize: 12
                        color: wine
                        leftPadding: 8
                        selectByMouse: true
                        onTextEdited: {
                            if (texts) textQuery = text
                            else backgroundQuery = text
                        }
                        background: Rectangle {
                            color: Night.color((typeof win !== "undefined" && win.night === true), "#fffaf7", "surface")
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
                        Accessible.name: qsTr("Очистить поиск")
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
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#f7e9e3", "surface")
                    radius: 7
                    border.color: Night.color((typeof win !== "undefined" && win.night === true), "#eaccc7", "edge")
                    Column {
                        id: emptyBody
                        x: 10
                        y: 10
                        width: parent.width - 20
                        spacing: 5
                        Note {
                            width: parent.width
                            text: (texts ? drafts.length : bg.length) ? qsTr("Ничего не найдено") :
                                  (texts ? qsTr("Текстов пока нет") : qsTr("Фонов пока нет"))
                            font.bold: true
                            color: wine
                        }
                        Note {
                            width: parent.width
                            wrapMode: Text.Wrap
                            font.pixelSize: 12
                            color: Night.color((typeof win !== "undefined" && win.night === true), "#75495f", "ink")
                            text: (texts ? drafts.length : bg.length) ? qsTr("Проверьте запрос или очистите поиск.") :
                                (texts ? qsTr("Перенесите слой в материалы или извлеките текст с изображения.") :
                                         qsTr("Добавьте изображения через импорт."))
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
                        color: paper
                        radius: 5
                        border.width: 2
                        border.color: inUse ? berry : tileHit.containsMouse ? win.skin("#be7c8b", "edge") : line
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
                            color: materialTile.inUse ? Night.color((typeof win !== "undefined" && win.night === true), "#982744", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#f7e8e4", "surface")
                            Note {
                                id: nameLabel
                                anchors.fill: parent
                                anchors.leftMargin: 4
                                anchors.rightMargin: 4
                                font.pixelSize: 10
                                color: materialTile.inUse ? Night.color((typeof win !== "undefined" && win.night === true), "#fff6ee", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#67394e", "ink")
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
                                color: Night.color((typeof win !== "undefined" && win.night === true), "#982744", "surface")
                                z: -1
                            }
                            Accessible.name: qsTr("Текущий фон слайда")
                        }
                        StudioButton {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            text: "×"
                            implicitHeight: 22
                            implicitWidth: 22
                            Accessible.name: qsTr("Убрать фон из материалов")
                            onClicked: studio.action("assets", modelData.originalIndex)
                            ToolTip.visible: hovered
                            ToolTip.text: qsTr("Убрать из заготовок")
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
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#fffaf7", "surface")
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
                                    Accessible.name: qsTr("Удалить текст из материалов")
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
                                    text: qsTr("＋ Слой")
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
                                    text: qsTr("Заменить")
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
                    text: compact || leftTight ? qsTr("＋ Импорт") : qsTr("＋ Добавить материалы")
                    onClicked: win.beginImport()
                }
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            objectName: "editorCanvasSurround"
            readonly property bool nightSurface: win.night
            readonly property color topTone: nightSurface ? win.skin("#302630","surface") : "#f9eeea"
            readonly property color bottomTone: nightSurface ? win.skin("#40303d","surface") : "#f1dfdc"
            readonly property color markerTone: nightSurface ? win.skin("#98758a","surface") : "#b68b95"
            readonly property color dividerTone: nightSurface ? win.skin("#614959","surface") : "#dcc1c2"
            readonly property color textTone: nightSurface ? win.skin("#ebced9","ink") : "#72475d"
            id: canvasSurround
            color: topTone
            gradient: Gradient {
                GradientStop { position: 0; color: canvasSurround.topTone }
                GradientStop { position: 1; color: canvasSurround.bottomTone }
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
                            color: canvasSurround.markerTone
                        }
                        Rectangle {
                            width: 1; height: 14
                            anchors.verticalCenter: parent.verticalCenter
                            x: parent.onRightEdge ? 15 : 3
                            color: canvasSurround.markerTone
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
                color: canvasSurround.dividerTone
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !previewing && editor.barFade>0
                opacity: editor.barFade
                enabled: !editor.minimal
                y: editor.toolMargin-51
                spacing: 4
                StudioButton {
                    lightStage: !canvasSurround.nightSurface
                    kind: StudioButton.Mode
                    objectName: "textMode"
                    text: qsTr("Текст")
                    selected: mode === 0
                    onClicked: mode = 0
                }
                StudioButton {
                    lightStage: !canvasSurround.nightSurface
                    kind: StudioButton.Mode
                    objectName: "backgroundMode"
                    text: qsTr("Фон")
                    selected: mode === 1
                    onClicked: mode = 1
                }
                StudioButton {
                    lightStage: !canvasSurround.nightSurface
                    kind: StudioButton.Mode
                    objectName: "ocrMode"
                    text: qsTr("Область OCR")
                    selected: mode === 2
                    onClicked: mode = 2
                }
                Item {
                    width: 13
                    height: 35
                    Rectangle { anchors.centerIn: parent; width: 1; height: 19; color: canvasSurround.nightSurface ? win.skin("#775969","surface") : canvasSurround.dividerTone }
                }
                StudioButton {
                    lightStage: !canvasSurround.nightSurface
                    kind: StudioButton.Toggle
                    text: qsTr("Сетка")
                    enabled: mode !== 2
                    selected: grid && mode !== 2
                    onClicked: grid = !grid
                }
                StudioButton {
                    lightStage: !canvasSurround.nightSurface
                    kind: StudioButton.Toggle
                    id: snap
                    text: qsTr("Привязка")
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
                    color: canvasSurround.textTone
                    font.pixelSize: 12
                    text: compact ? qsTr("Вид") : qsTr("Просмотр")
                }
                StudioButton {
                    lightStage: !canvasSurround.nightSurface
                    kind: StudioButton.Header
                    objectName: "viewOut"; text: "−"; width: 32; height: 26
                    enabled: view.factor>1
                    Accessible.name: qsTr("Уменьшить просмотр")
                    onClicked: view.change(view.factor/1.4)
                }
                Note {
                    height: 26; width: 47
                    horizontalAlignment: Text.AlignHCenter
                    color: canvasSurround.nightSurface ? cream : canvasSurround.textTone
                    font.pixelSize: 13
                    text: Math.round(view.factor*100)+"%"
                }
                StudioButton {
                    lightStage: !canvasSurround.nightSurface
                    kind: StudioButton.Header
                    objectName: "viewIn"; text: "+"; width: 32; height: 26
                    enabled: view.factor<6
                    Accessible.name: qsTr("Увеличить просмотр")
                    onClicked: view.change(view.factor*1.4)
                }
                StudioButton {
                    lightStage: !canvasSurround.nightSurface
                    kind: StudioButton.Header
                    objectName: "fit"; text: qsTr("Вписать"); height: 26
                    onClicked: view.fit()
                }
                StudioButton {
                    lightStage: !canvasSurround.nightSurface
                    kind: StudioButton.Mode
                    objectName: "hand"; text: qsTr("Рука"); height: 26
                    enabled: view.factor>1
                    selected: view.hand
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Перемещайте вид мышью или зажмите среднюю кнопку")
                    onClicked: view.hand=!view.hand
                }
                Note {
                    height: 26; color: canvasSurround.textTone; font.pixelSize: 12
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
                Accessible.name: qsTr("Холст слайда")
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
                Rectangle { anchors.fill: parent; color: win.skin("#f7e7db", "surface") }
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
                            color: Night.color((typeof win !== "undefined" && win.night === true), "#779d495d", "surface")
                        }
                        Rectangle {
                            y: (index + 1) * parent.height / 10
                            height: 1
                            width: parent.width
                            color: Night.color((typeof win !== "undefined" && win.night === true), "#779d495d", "surface")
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
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#22ffda99", "surface")
                        border.color: Night.color((typeof win !== "undefined" && win.night === true), "#e4a957", "edge")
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
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#29c62052", "surface")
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
                        border.color: Night.color((typeof win !== "undefined" && win.night === true), "#bc1d52", "edge"); border.width: 2
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#16dc2154", "surface")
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
                    border.color: Night.color((typeof win !== "undefined" && win.night === true), "#c82250", "edge")
                    border.width: 1
                    Rectangle {
                        width: parent.width - 2
                        height: parent.height - 2
                        anchors.centerIn: parent
                        color: "transparent"
                        border.color: Night.color((typeof win !== "undefined" && win.night === true), "#fff2e9", "edge")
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
            color: Night.color((typeof win !== "undefined" && win.night === true), "#fff6ee", "surface")
            border.color: Night.color((typeof win !== "undefined" && win.night === true), "#e5bfc3", "edge")
            // Artwork stays on the paper, not on the scrolling tools.
            Image {
                objectName: "inspectorTeaPattern"
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: Math.min(parent.width, 270)
                height: width * (196 / 270)
                source: win.night ? "InspectorTeaNight.svg" : "InspectorTea.svg"
                opacity: win.night ? .54 : .76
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
                        text: [qsTr("Текстовые слои"), rightTight ? qsTr("Фон") : qsTr("Положение фона"), rightTight ? "OCR" : qsTr("Распознавание")][mode]
                        objectName: "textLayersHeading"
                        font.family: serif
                        font.bold: true
                        font.pixelSize: rightTight ? 12 : compact ? 19 : 22
                        leftPadding: mode === 0 ? 24 : 17
                        color: wine
                        Rectangle { x: mode === 0 ? 6 : 0; anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; rotation:45; color: berry; border.color:Night.color((typeof win !== "undefined" && win.night === true), "#ad7d5a", "edge") }
                    }
                    Note {
                        visible: mode !== 0
                        width: parent.width; height: 17
                        font.pixelSize: 11; font.bold: true; color: Night.color((typeof win !== "undefined" && win.night === true), "#80546c", "ink")
                        text: mode === 1 ? backgroundName(slide.image, pos) : qsTr("РАСПОЗНАВАНИЕ · RU / EN")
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
                                text: (groupSelected ? qsTr("Выбрано ") + studio.selection.length : qsTr("Слои ") + slide.layers.length) + " ↗"
                                Accessible.name: qsTr("Развернуть список текстовых слоёв")
                                ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                                contentItem: Note {
                                    text: expandLayerKey.text
                                    color: Night.color((typeof win !== "undefined" && win.night === true), "#78344f", "ink"); font.bold: true; font.pixelSize: 11
                                    horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                }
                                onClicked: expandedLayers.reveal()
                            }
                            StudioButton {
                                objectName: "newLayer"
                                kind: StudioButton.Minor
                                Layout.preferredWidth: rightTight ? 25 : 66
                                Layout.preferredHeight: 25
                                text: rightTight ? "+" : qsTr("+  Текст")
                                Accessible.name: qsTr("Создать текстовый слой")
                                ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                                onClicked: { studio.action("add"); editor.editText() }
                            }
                            StudioButton {
                                id: layerMenuKey
                                objectName: "layerMenuKey"
                                kind: StudioButton.Minor
                                Layout.preferredWidth: 26; Layout.preferredHeight: 25
                                text: "⋯"
                                Accessible.name: qsTr("Действия со всеми слоями")
                                ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                                selected: layerTools.visible && layerTools.bulk
                                HoverHandler { id: layersMenuPointer }
                                onClicked: layerTools.openFor(layerMenuKey, -1, layersMenuPointer.hovered
                                                              ? layersMenuPointer.point.position : Qt.point(width/2,height/2))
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
                            onContext: (i,item,at) => editor.layerContext(i,item,at)
                            onRearrange: (from, to) => studio.reorderLayer(from,to)
                        }
                        Note {
                            visible: !rightTight
                            width: parent.width; height: 15
                            font.pixelSize: 10; color: Night.color((typeof win !== "undefined" && win.night === true), "#775362", "ink")
                            text: qsTr("Верхний слой спереди  ·  Shift + клик для группы")
                            elide: Text.ElideRight
                        }
                    }
                    Rectangle {
                        id: captionDockSection
                        objectName: "captionDock"
                        visible: mode === 0
                        width: parent.width
                        height: dockColumn.implicitHeight + 2
                        radius: 6
                        color: win.skin("#fffdfb", "surface")
                        border.width: input.activeFocus && !editor.captionDetached ? 2 : 1
                        border.color: input.activeFocus && !editor.captionDetached
                                      ? win.skin("#aa254e", "edge") : line
                        Column {
                            id: dockColumn
                            x: 1; y: 1
                            width: parent.width-2
                            Item {
                                objectName: "captionDockHeading"
                                width: parent.width; height: 26
                                Row {
                                    x: 9
                                    height: parent.height
                                    spacing: 6
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 4; height: 4; radius: 1; rotation: 45
                                        color: win.skin("#a04768", "accent")
                                        opacity: .8
                                    }
                                    Note {
                                        height: parent.height
                                        width: Math.max(0, dockColumn.width - 44)
                                        text: qsTr("СОДЕРЖАНИЕ")
                                        color: win.skin("#74354e", "ink")
                                        font.pixelSize: rightTight ? 9 : 10
                                        font.bold: true; font.letterSpacing: .7
                                    }
                                }
                                Button {
                                    id: floatCaptionKey
                                    objectName: editor.captionDetached ? "dockCaptionFromSidebar" : "floatCaption"
                                    anchors.right: parent.right; anchors.rightMargin: 3
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 24; height: 24
                                    padding: 0; hoverEnabled: true
                                    Accessible.name: editor.captionDetached ? qsTr("Вернуть в панель")
                                                     : qsTr("Вынести содержание в отдельное окно")
                                    ToolTip.visible: hovered
                                    ToolTip.delay: 400
                                    ToolTip.text: Accessible.name
                                    onClicked: editor.captionDetached ? editor.dockCaption() : editor.floatCaption()
                                    background: Rectangle {
                                        anchors.margins: 2; radius: 4
                                        color: floatCaptionKey.hovered || floatCaptionKey.down
                                               ? win.skin("#f0d7dc", "surface") : "transparent"
                                        border.width: floatCaptionKey.visualFocus ? 1 : 0
                                        border.color: win.skin("#a44765", "edge")
                                    }
                                    contentItem: Item {
                                        Item {
                                            id: diagonalMark
                                            anchors.centerIn: parent
                                            width: 13; height: 13
                                            rotation: editor.captionDetached ? 180 : 0
                                            opacity: floatCaptionKey.hovered || floatCaptionKey.visualFocus ? 1 : .62
                                            readonly property color ink: win.skin("#90445f", "ink")
                                            Behavior on opacity {
                                                enabled: editor.motion && !win.themeChanging
                                                NumberAnimation { duration: 120 }
                                            }
                                            Rectangle { x: 1.8; y: 6; width: 9; height: 1.35; radius: .68; rotation: -45; color: diagonalMark.ink }
                                            Rectangle { x: 5.3; y: 2; width: 5.6; height: 1.35; radius: .68; color: diagonalMark.ink }
                                            Rectangle { x: 9.55; y: 2; width: 1.35; height: 5.6; radius: .68; color: diagonalMark.ink }
                                        }
                                    }
                                }
                            }
                            Rectangle {
                                visible: !editor.captionDetached
                                x: 7; width: parent.width - 14; height: 1
                                color: win.skin("#e7cbd0", "edge")
                                opacity: .55
                            }
                            Item {
                                id: dockedCaption
                                width: parent.width
                                height: editor.captionDetached ? 0
                                      : rightTight ? (compact ? 64 : 76) : win.height < 720 ? 66 : 80
                            }
                        }
                    }
                    Row {
                        visible: mode === 0 && !rightTight
                        width: parent.width
                        spacing: 6
                        StudioButton {
                            text: qsTr("В заготовки")
                            width: (parent.width - parent.spacing) / 2
                            onClicked: studio.action("saveText")
                        }
                        StudioButton {
                            objectName: "rewriteText"
                            text: qsTr("Переписать")
                            width: (parent.width - parent.spacing) / 2
                            enabled: !!String(activeLayer.text || "").trim()
                            onClicked: ai.begin(String(activeLayer.text || ""), studio.selected, pos)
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
                            text: qsTr("Переписать")
                            enabled: !!String(activeLayer.text || "").trim()
                            onClicked: ai.begin(String(activeLayer.text || ""), studio.selected, pos)
                        }
                        StudioSection { width: parent.width; text: qsTr("ОФОРМЛЕНИЕ") }
                        FontTrigger {
                            objectName: "compactFont"
                            width: parent.width; height: 32
                            text: qsTr("Шрифт  ▾")
                            Accessible.description: qsTr("Выбрать шрифт для текущего слоя")
                        }
                        Row {
                            width: parent.width
                            spacing: 4
                            StudioButton {
                                width: (parent.width-8)/3; height: 30
                                objectName: "compactBold"
                                text: qsTr("Ж")
                                selected: !!activeLayer.bold
                                Accessible.name: qsTr("Полужирный")
                                onClicked: edit("bold", !activeLayer.bold)
                            }
                            StudioButton {
                                width: (parent.width-8)/3; height: 30
                                objectName: "compactItalic"
                                text: qsTr("К")
                                selected: !!activeLayer.italic
                                Accessible.name: qsTr("Курсив")
                                onClicked: edit("italic", !activeLayer.italic)
                            }
                            StudioButton {
                                width: (parent.width-8)/3; height: 30
                                objectName: "compactAlign"
                                text: ["⇤", "≡", "⇥"][activeLayer.align || 0]
                                Accessible.name: qsTr("Выравнивание текста")
                                ToolTip.visible: hovered; ToolTip.delay: 400
                                ToolTip.text: Accessible.name
                                onClicked: edit("align", ((activeLayer.align || 0)+1)%3)
                            }
                        }
                        StudioButton {
                            objectName: "compactPalette"
                            width: parent.width; height: 31
                            leftPadding: 18
                            text: qsTr("Палитра")
                            Accessible.description: qsTr("Цвет текста ")+activeLayer.color
                            Rectangle {
                                x: 10; anchors.verticalCenter: parent.verticalCenter
                                width: 15; height: 15; radius: 8
                                color: activeLayer.color || "#391e2c"
                                border.color: Night.color((typeof win !== "undefined" && win.night === true), "#ad7883", "edge")
                            }
                            onClicked: colorPicker.begin(activeLayer.color || "#391e2c")
                        }
                        StudioButton {
                            id: placementMenuKey
                            objectName: "placementMenuKey"
                            width: parent.width; height: 46
                            kind: StudioButton.Minor
                            selected: placementTools.visible
                            text: qsTr("Размер и место")
                            Accessible.name: qsTr("Размер шрифта, ширина и положение текста")
                            contentItem: Column {
                                Note {
                                    width: parent.width; height: 23
                                    text: qsTr("Параметры  ⋯")
                                    font.pixelSize: 13; font.bold: true
                                    color: placementTools.visible ? cream : wine
                                    horizontalAlignment: Text.AlignHCenter
                                }
                                Note {
                                    width: parent.width; height: 17
                                    text: activeLayer.size+" px   ·   "+Math.round(100*(activeLayer.width||.8))+" %"
                                    font.pixelSize: 11
                                    color: placementTools.visible ? cream : win.skin("#714058", "ink")
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }
                            onClicked: placementTools.open()
                        }
                    }

                    StudioSection { visible: mode===0 && !rightTight; width: parent.width; text: qsTr("ОФОРМЛЕНИЕ") }
                    Row {
                        visible: mode === 0 && !rightTight
                        width: parent.width
                        spacing: 5
                        FontTrigger {
                            objectName: "fontPickerButton"
                            text: qsTr("Шрифт  ▾")
                            Accessible.description: qsTr("Выбрать шрифт для текущего текстового слоя")
                            width: parent.width - 117
                        }
                        StudioButton {
                            text: qsTr("Ж")
                            selected: !!activeLayer.bold
                            onClicked: edit("bold", !activeLayer.bold)
                        }
                        StudioButton {
                            text: qsTr("К")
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
                                Accessible.name: qsTr("Цвет ")+modelData
                                onClicked: edit("color", modelData)
                                background: Rectangle {
                                    anchors.centerIn: parent; width: 24; height: 24; radius: 12
                                    color: modelData
                                    border.width: parent.visualFocus || String(activeLayer.color).toLowerCase()===modelData.toLowerCase() ? 3 : 1
                                    border.color: parent.hovered || parent.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#d22357", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#ba8d99", "edge")
                                }
                                contentItem: Item {}
                            }
                        }
                        StudioButton {
                            objectName: "openPalette"
                            kind: StudioButton.Minor
                            Layout.preferredWidth: 65
                            text: qsTr("Палитра")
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
                            Accessible.name: qsTr("Сбросить положение фона")
                            onClicked: studio.background(1, 0, 0)
                        }
                    }
                    StudioCheck {
                        objectName: "seeOriginal"
                        motion: editor.motion
                        visible: mode===2 && !!sourcePhoto
                        width: parent.width
                        text: qsTr("Показать оригинал")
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
                            text: rightTight ? qsTr("Читать") : qsTr("Извлечь текст")
                            enabled: crop.width * slide.image.w >= 5 && crop.height * slide.image.h >= 5
                            onClicked: studio.area(crop, false, editor.original)
                        }
                        StudioButton {
                            Layout.fillWidth: true
                            objectName: "clean"
                            text: rightTight ? qsTr("Очистить") : qsTr("Очистить фон")
                            enabled: !editor.original && crop.width * slide.image.w >= 5 && crop.height * slide.image.h >= 5
                            onClicked: studio.area(crop, true)
                        }
                    }
                    Note {
                        visible: !rightTight
                        width: parent.width
                        wrapMode: Text.Wrap
                        font.pixelSize: 12
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#88475f", "ink")
                        text: mode === 2 ? (original ? qsTr("На оригинале можно распознать область. Для очистки вернитесь к копии.") : qsTr("Обведите надпись или нажмите на рамку. Очистка создаст копию.")) : mode === 1 ? qsTr("Увеличьте фон и перетащите его мышью.") : activeLayer.hidden ? qsTr("Скрытый слой не виден на холсте и в PNG. Текст можно менять.") : qsTr("Тяните текст мышью. Двойной клик открывает правку.")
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
        color: Night.color((typeof win !== "undefined" && win.night === true), "#392433", "surface")
        clip: true
        readonly property bool minimal: editor.stealth && !previewing
        readonly property real split: Math.max(270,actions.x-30)
        Rectangle {
            visible: !mast.minimal
            width: mast.split
            height: parent.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Night.color((typeof win !== "undefined" && win.night === true), "#f6c4c8", "surface") }
                GradientStop { position: .42; color: Night.color((typeof win !== "undefined" && win.night === true), "#fff5e6", "surface") }
                GradientStop { position: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#ffe8de", "surface") }
            }
            Rectangle {
                height: 106; width: 44; rotation: 21
                anchors.verticalCenter: parent.verticalCenter
                x: parent.width-27
                color: Night.color((typeof win !== "undefined" && win.night === true), "#ffe8de", "surface")
            }
            Rectangle {
                x: parent.width-1
                y: -14; width: 3; height: 88
                color: Night.color((typeof win !== "undefined" && win.night === true), "#cda677", "surface"); rotation: 21
            }
            Image {
                anchors.left: parent.left; anchors.bottom: parent.bottom
                visible: !editor.compact
                width: 210; height: 98
                source: ((typeof win !== "undefined" && win.night === true) ? "RailPatternNight.svg" : "RailPattern.svg")
                fillMode: Image.Tile
                sourceSize: Qt.size(83,117)
                opacity: .35
            }
            Image {
                id: clockFace
                x: -22; y: -10
                width: 79; height: 79
                sourceSize: Qt.size(200,200)
                source: ((typeof win !== "undefined" && win.night === true) ? "DialNight.svg" : "Dial.svg")
                rotation: (editor.leftOpen?18:0)+(editor.rightOpen?35:0)+(editor.bottomOpen?30:0)+(home.hovered?14:0)
                Behavior on rotation { enabled: editor.motion; NumberAnimation {duration:260; easing.type:Easing.OutCubic} }
            }
            Image {
                x: 1; width: 45; height: 45
                anchors.verticalCenter: parent.verticalCenter
                sourceSize: Qt.size(90,90); source: (win.night ? "crestNight.svg" : "crest.svg")
            }
            Image {
                id: headerFlourish
                objectName: "editorHeaderFlourish"
                readonly property real room: Math.max(0, mast.split - 20 - nameCluster.x - nameCluster.width - 12)
                visible: width >= 48
                anchors.right: parent.right; anchors.rightMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(123, room); height: 36
                sourceSize: Qt.size(246,72)
                source: win.night ? "flourishNight.svg" : "flourish.svg"
                fillMode: Image.PreserveAspectFit
            }
        }
        Rectangle { width: parent.width; height: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#cba275", "surface"); anchors.bottom: parent.bottom }
        RowLayout {
            id: nameCluster
            x: mast.minimal?10:65
            height: parent.height
            // Title and navigation are laid out first, independently of background jobs.
            width: Math.max(0, Math.min(mast.split - x - 9,
                   95 + spacing + Math.ceil(Math.max(nameLabelHead.implicitWidth,
                                                   mast.minimal ? 0 : projectStatus.implicitWidth))))
            spacing: compact ? 8 : 14
            StudioButton {
                id: home
                text: qsTr("‹  Проекты")
                objectName: "home"
                kind: mast.minimal ? StudioButton.Header : StudioButton.Paper
                selected: !mast.minimal
                Layout.preferredHeight: mast.minimal?27:33
                Layout.preferredWidth: 95
                onClicked: win.backToProjects()
            }
            Column {
                Layout.fillWidth: true
                spacing: 1
                Note {
                    id: projectStatus
                    objectName: "editorProjectStatus"
                    width: parent.width
                    visible: !mast.minimal
                    font.pixelSize: 9; font.letterSpacing: .95; font.bold: true
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#905169", "ink")
                    text: studio.dirty ? qsTr("TEAPOTGRID   ♦   АВТОСОХРАНЕНИЕ…")
                          : pos < 0 ? qsTr("TEAPOTGRID   ♦   ЧЕРНОВИК")
                          : studio.slideDirty ? qsTr("TEAPOTGRID   ♦   ЧЕРНОВЫЕ ПРАВКИ")
                          : qsTr("TEAPOTGRID   ♦   СЛАЙД СОХРАНЁН")
                }
                Note {
                    width: parent.width
                    id: nameLabelHead
                    objectName: "editorProjectTitle"
                    text: projectName
                    font.family: serif
                    font.bold: true
                    font.pixelSize: mast.minimal ? 16 : compact ? 15 : 17
                    color: mast.minimal ? cream : win.skin("#621933", "ink")
                }
            }
        }
        ModelInstallTracker {
            id: editorModelTracker
            objectName: "editorModelTracker"
            readonly property real freeLeft: nameCluster.x + nameCluster.width + 10
            readonly property real freeRight: headerFlourish.visible ? headerFlourish.x - 10 : mast.split - 10
            readonly property real freeWidth: Math.max(0, freeRight - freeLeft)
            visible: hasTask && !mast.minimal && !editor.previewing && freeWidth >= 24
            compact: width < 165
            iconOnly: width < 85
            progressOnly: width < 135
            fontDownloading: studioFonts.pending !== ""
            fontPhase: studioFonts.status
            rewritingText: !!service && service.busy
            motion: editor.motion
            width: Math.min(198, freeWidth)
            height: 34
            anchors.verticalCenter: parent.verticalCenter
            // Keep the intended center whenever the free margins allow it.
            x: Math.max(freeLeft, Math.min(freeRight - width, Math.round((mast.split - width) / 2)))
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
                    Accessible.name: qsTr("Отменить действие")
                    ToolTip.visible: hovered; ToolTip.delay: 550
                    ToolTip.text: qsTr("Отменить · Ctrl+Z")
                    onClicked: studio.action("undo")
                }
                StudioButton {
                    objectName: "editorRedo"
                    kind: StudioButton.Header; text: "↷"
                    width: 33; height: actions.h
                    enabled: studio.redoable
                    Accessible.name: qsTr("Повторить действие")
                    ToolTip.visible: hovered; ToolTip.delay: 550
                    ToolTip.text: qsTr("Повторить · Ctrl+Shift+Z")
                    onClicked: studio.action("redo")
                }
            }
            Rectangle {
                visible: !previewing && !mast.minimal
                width: 1; height: actions.h-8; y: 4
                color: Night.color((typeof win !== "undefined" && win.night === true), "#976575", "surface")
            }
            StudioButton {
                objectName: "stealthSwitch"
                visible: !previewing
                height: actions.h
                kind: StudioButton.Mode
                selected: editor.stealth
                text: editor.stealth?qsTr("Вернуть панели · F9"):qsTr("Скрытный режим")
                ToolTip.visible: hovered; ToolTip.delay: 550
                ToolTip.text: qsTr("Редактирование без панелей · F9")
                onClicked: editor.toggleStealth()
            }
            StudioButton {
                kind: StudioButton.Header
                id: previewButton
                objectName: "editorPreview"
                text: previewing ? qsTr("В редактор") : (compact || editor.stealth ? qsTr("Просмотр") : qsTr("Предпросмотр"))
                height: actions.h
                ToolTip.visible: hovered; ToolTip.delay: 550
                ToolTip.text: previewing ? qsTr("Назад · Esc") : qsTr("Чистый просмотр · F8")
                onClicked: togglePreview()
            }
            StudioButton {
                kind: StudioButton.Primary
                objectName: "exportAll"
                text: qsTr("Экспорт PNG  ↗")
                height: actions.h
                enabled: slides.length > 0
                ToolTip.visible: hovered && slides.length === 0
                ToolTip.text: qsTr("Сначала сохраните черновик как новый слайд")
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
        Accessible.name: (panelMode===2 ? qsTr("Свернуть до компактного вида · ") : panelMode===1 ? qsTr("Скрыть панель · ") : qsTr("Открыть панель · "))
                         + [qsTr("Материалы"),qsTr("Текст и фон"),qsTr("Слайды")][panelIndex]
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
            color: parent.down ? Night.color((typeof win !== "undefined" && win.night === true), "#ffd6ad", "surface") : parent.panelMode===1 ? Night.color((typeof win !== "undefined" && win.night === true), "#be778f", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#b76782", "surface")
            opacity: parent.hovered || parent.visualFocus ? 1 : parent.panelMode===0 ? .50 : .90
            border.width: parent.visualFocus ? 1 : 0
            border.color: Night.color((typeof win !== "undefined" && win.night === true), "#ffe0ad", "edge")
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
        color: Night.color((typeof win !== "undefined" && win.night === true), "#fff2e8", "surface")
        readonly property bool slim: editor.bottomMode===1
        readonly property bool narrow: width<820
        Rectangle { width: parent.width; height: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#c69082", "surface") }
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
                color: Night.color((typeof win !== "undefined" && win.night === true), "#f7e0dd", "surface")
                border.color: Night.color((typeof win !== "undefined" && win.night === true), "#e5bcb9", "edge")
                radius: 8
                Image {
                    source: ((typeof win !== "undefined" && win.night === true) ? "SlideRailMotifNight.svg" : "SlideRailMotif.svg"); fillMode: Image.Tile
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
                            text: qsTr("Слайды")
                            color: wine; font.family: serif; font.pixelSize: 17; font.bold: true
                        }
                        Rectangle {
                            width: numberOfSlides.implicitWidth+12; height: 20; radius: 5
                            color: Night.color((typeof win !== "undefined" && win.night === true), "#efcbcc", "surface")
                            Note {
                                id: numberOfSlides
                                anchors.centerIn: parent
                                text: String(slides.length)
                                font.bold: true; font.pixelSize: 11; color: wine
                                Accessible.name: qsTr("Сохранённых слайдов: ") + slides.length
                            }
                        }
                    }
                    StudioButton {
                        objectName: "openUnsavedSlide"
                        Layout.fillWidth: true
                        Layout.preferredHeight: storyPanel.slim ? 26 : 27
                        kind: StudioButton.Minor
                        text: qsTr("Черновик")
                        selected: pos === -1
                        ToolTip.visible: hovered; ToolTip.delay: 450
                        ToolTip.text: qsTr("Вернуться к черновику, который ещё не добавлен в карусель")
                        onClicked: { studio.choose(-1); page.forceActiveFocus(Qt.OtherFocusReason) }
                    }
                    Note {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 14
                        visible: !storyPanel.slim
                        horizontalAlignment: Text.AlignHCenter
                        text: pos < 0 ? qsTr("Не входит в экспорт") :
                              studio.slideDirty ? qsTr("Есть несохранённые правки") : qsTr("Выбран слайд ")+(pos+1)
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#774859", "ink"); font.pixelSize: 10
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
                color: Night.color((typeof win !== "undefined" && win.night === true), "#fcebea", "surface")
                border.color: Night.color((typeof win !== "undefined" && win.night === true), "#e8c6c1", "edge")
                radius: 8
                Image {
                    id: railMotif
                    objectName: "slideLaneMotif"
                    anchors.fill: parent
                    anchors.margins: 2
                    source: ((typeof win !== "undefined" && win.night === true) ? "SlideRailMotifNight.svg" : "SlideRailMotif.svg")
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
                        text: qsTr("ПОРЯДОК ЭКСПОРТА")
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#81495d", "ink"); font.bold: true; font.letterSpacing: .9; font.pixelSize: 9
                    }
                    Note {
                        visible: ribbon.canScroll && slideLane.width>260
                        text: qsTr("Прокрутка")
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#81495d", "ink"); font.pixelSize: 10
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
                        background: Rectangle { radius: 3; color: Night.color((typeof win !== "undefined" && win.night === true), "#eac9cb", "surface") }
                        contentItem: Rectangle {
                            implicitWidth: 25; implicitHeight: 5
                            radius: 3; color: parent.pressed ? Night.color((typeof win !== "undefined" && win.night === true), "#a04060", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#b9667c", "surface")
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
                        color: index === ribbonTo ? Night.color((typeof win !== "undefined" && win.night === true), "#edafbd", "surface") : index===pos ? Night.color((typeof win !== "undefined" && win.night === true), "#ffe2e5", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#f1ded8", "surface")
                        opacity: index===ribbonFrom ? .55 : 1
                        Behavior on color {enabled: editor.motion && !win.themeChanging;ColorAnimation { duration: 105 }}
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
                            border.color: Night.color((typeof win !== "undefined" && win.night === true), "#713144", "edge")
                            color: Night.color((typeof win !== "undefined" && win.night === true), "#ffc568", "surface")
                            Accessible.name: qsTr("Черновые правки не входят в экспорт")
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
                            color: gripHover.hovered || reorderDrag.active ? Night.color((typeof win !== "undefined" && win.night === true), "#ffced7", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#fff3e9", "surface")
                            border.color: Night.color((typeof win !== "undefined" && win.night === true), "#b77988", "edge")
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
                        source: ((typeof win !== "undefined" && win.night === true) ? "stackNight.svg" : "stack.svg")
                        opacity: .8
                    }
                    Column {
                        width: Math.max(0,parent.width - (storyPanel.slim ? 30 : 38))
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Note {
                            text: qsTr("Пока нет слайдов")
                            width: parent.width
                            color: wine; font.bold: true; font.pixelSize: storyPanel.slim ? 11 : 13
                        }
                        Note {
                            text: qsTr("Сохрани холст как первый слайд")
                            visible: !storyPanel.slim
                            width: parent.width
                            color: Night.color((typeof win !== "undefined" && win.night === true), "#865367", "ink"); font.pixelSize: 11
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
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#c28b93", "surface")
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 6; height: 6; rotation: 45; radius: 1
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#b86f83", "surface"); border.color: Night.color((typeof win !== "undefined" && win.night === true), "#fff0e7", "edge")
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
                    text: qsTr("СОХРАНЕНИЕ")
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#81495d", "ink"); font.bold: true; font.letterSpacing: .9; font.pixelSize: 9
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    StudioButton {
                        objectName: "overwriteSlide"
                        text: storyPanel.narrow || storyPanel.slim ? qsTr("Обновить") : qsTr("Обновить слайд")
                        Layout.fillWidth: true; Layout.minimumWidth: 76
                        Layout.preferredHeight: 31
                        enabled: pos >= 0 && studio.slideDirty && studio.busy === ""
                        ToolTip.visible: hovered; ToolTip.delay: 450
                        ToolTip.text: qsTr("Сохранить правки в выбранном слайде, не меняя порядок")
                        onClicked: studio.saveSlide(false)
                    }
                    StudioButton {
                        objectName: "saveNewSlide"
                        text: storyPanel.narrow || storyPanel.slim ? qsTr("Новый слайд") : qsTr("Сохранить как новый")
                        Layout.fillWidth: true; Layout.minimumWidth: 109
                        Layout.preferredHeight: 31
                        kind: StudioButton.Primary
                        enabled: studio.busy === ""
                        ToolTip.visible: hovered; ToolTip.delay: 450
                        ToolTip.text: qsTr("Добавить снимок холста в конец карусели")
                        onClicked: studio.saveSlide(true)
                    }
                    StudioButton {
                        visible: storyPanel.slim
                        text: "×"
                        objectName: storyPanel.slim ? "removeSlide" : ""
                        Accessible.name: qsTr("Удалить слайд")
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
                        text: qsTr("Порядок")
                        font.pixelSize: 10; color: Night.color((typeof win !== "undefined" && win.night === true), "#81495d", "ink")
                        visible: !storyPanel.narrow
                    }
                    StudioButton {
                        text: "‹"; kind: StudioButton.Minor
                        Layout.preferredWidth: 28; Layout.preferredHeight: 26
                        objectName: "moveSlideLeft"
                        Accessible.name: qsTr("Переместить слайд левее")
                        ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                        enabled: pos > 0
                        onClicked: studio.action("shift", -1)
                    }
                    StudioButton {
                        text: "›"; kind: StudioButton.Minor
                        Layout.preferredWidth: 28; Layout.preferredHeight: 26
                        objectName: "moveSlideRight"
                        Accessible.name: qsTr("Переместить слайд правее")
                        ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: Accessible.name
                        enabled: pos >= 0 && pos + 1 < slides.length
                        onClicked: studio.action("shift", 1)
                    }
                    Item { Layout.fillWidth: true }
                    StudioButton {
                        text: storyPanel.narrow ? qsTr("Из фото") : qsTr("Черновик из фото")
                        objectName: "chooseImportedDraft"
                        kind: StudioButton.Minor; Layout.preferredHeight: 26
                        visible: (doc.importDrafts || []).length > 1
                        onClicked: importDraftMenu.open()
                    }
                    StudioButton {
                        text: "×"; kind: StudioButton.Minor
                        objectName: !storyPanel.slim ? "removeSlide" : ""
                        Accessible.name: qsTr("Удалить слайд")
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
                title: qsTr("Заменить черновик фотографией")
                modal: true
                standardButtons: Dialog.Cancel
                background: Rectangle { color: paper; border.color: berry; radius: 8 }
                contentItem: ColumnLayout {
                    Note {
                        Layout.fillWidth: true
                        text: qsTr("Сохранённые слайды не изменятся. Чтобы не потерять прежний черновик, сначала сохраните его как новый.")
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
                            text: modelData.image.name || qsTr("Фото ")+(index+1)
                            onClicked: { studio.action("useImportDraft",index); importDraftMenu.close() }
                        }
                    }
                }
            }
            Dialog {
                id: removeDialog
                parent: Overlay.overlay
                anchors.centerIn: parent
                title: qsTr("Удалить выбранный слайд?")
                modal: true
                standardButtons: Dialog.Yes | Dialog.No
                onAccepted: studio.action("delete")
            }
        }
    }
}

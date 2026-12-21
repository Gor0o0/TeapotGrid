import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Dialog {
    id: rewrite
    objectName: "rewriteDialog"
    property var service: typeof rewriteService !== "undefined" ? rewriteService : null
    property int layerIndex: -1
    property int slideIndex: -1
    property string original: ""
    property string contextNote: ""
    property bool sameLayer: false
    readonly property bool cloud: service && service.mode === 0
    readonly property bool working: service && service.busy
    readonly property bool available: !!service && (cloud
        ? service.hasCloudKey && service.unbilledConfirmed : service.localReady)
    property bool pendingLocalCheck: false

    RewriteSetup {
        id: setup
        parent: rewrite.parent
        service: rewrite.service
        onContinueRequested: if (rewrite.available && !rewrite.visible) Qt.callLater(rewrite.open)
        onClosed: rewrite.pendingLocalCheck = false
    }
    readonly property int sourceLimit: cloud ? 16000 : 4000
    readonly property int requestLimit: cloud ? 2000 : 1000
    signal applyText(string newText)

    anchors.centerIn: parent
    width: Math.min(780, parent.width - 36)
    height: Math.min(566, parent.height - 34)
    modal: true
    padding: 16
    closePolicy: Popup.CloseOnEscape
    title: qsTr("Переписать текст")

    function begin(sourceText, selectedLayer, selectedSlide) {
        original = sourceText
        layerIndex = selectedLayer
        slideIndex = selectedSlide
        instruction.text = ""
        result.text = sourceText
        contextNote = ""
        if (available) {
            open()
        } else if (service && !cloud && (service.localState === "unknown" || service.localState === "checking")) {
            pendingLocalCheck = true
            setup.start()
            if (service.localState === "unknown") service.checkLocal()
        } else {
            setup.start()
        }
    }

    function generate() {
        if (!generateButton.enabled) return
        contextNote = ""
        service.start(original, instruction.text)
    }

    onOpened: instruction.forceActiveFocus(Qt.OtherFocusReason)
    onClosed: {
        if (service && service.busy) service.cancel()
        original = ""
        instruction.text = ""
        result.text = ""
        contextNote = ""
    }
    Connections {
        target: rewrite.service
        function onLocalChanged() {
            if (!rewrite.pendingLocalCheck) return
            if (rewrite.service.localState === "checking") return
            rewrite.pendingLocalCheck = false
            if (setup.visible && setup.choosing && rewrite.available) {
                setup.close()
                Qt.callLater(rewrite.open)
            }
        }
        function onCompleted(text) {
            if (!rewrite.visible) return
            result.text = text
            rewrite.contextNote = qsTr("Черновик готов. Проверьте текст перед применением.")
        }
        function onFailed(reason) {
            if (rewrite.visible) rewrite.contextNote = reason
        }
    }

    background: Rectangle { color: win.skin("#fff3eb", "surface"); border.color: win.skin("#b76c84", "edge"); border.width: 2; radius: 12 }
    header: Rectangle {
        height: 45; color: win.skin("#533044", "material"); radius: 10
        Text {
            anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
            verticalAlignment: Text.AlignVCenter
            text: rewrite.title; color: "#fffaf6"; font.pixelSize: 21; font.bold: true
            elide: Text.ElideRight
        }
    }

    contentItem: ColumnLayout {
        spacing: 9
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: providerColumn.implicitHeight + 16
            radius: 6; color: win.skin("#f5e1dc", "surface")
            ColumnLayout {
                id: providerColumn
                x: 9; y: 8; width: parent.width - 18
                spacing: 4
                Text {
                    Layout.fillWidth: true
                    color: win.skin("#76203e", "ink"); font.bold: true
                    text: !rewrite.service ? qsTr("Ручная правка")
                        : rewrite.cloud ? qsTr("Облако · Gemini Flash-Lite")
                        : qsTr("На устройстве · %1").arg(rewrite.service.localModel)
                    wrapMode: Text.Wrap
                }
                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    color: win.skin("#674153", "ink"); wrapMode: Text.Wrap
                    text: !rewrite.service ? qsTr("Черновик можно изменить вручную.")
                        : rewrite.cloud
                            ? (rewrite.available
                                ? qsTr("По кнопке исходник и запрос уйдут в Google. На бесплатном тарифе Google может использовать их для улучшения сервиса.")
                                : qsTr("Добавьте ключ Gemini, чтобы отправить запрос."))
                            : rewrite.available ? qsTr("Ollama обрабатывает текст и запрос на этом компьютере.")
                                : qsTr("Установите локальную модель, чтобы использовать ИИ.")
                }
                StudioButton {
                    objectName: "rewriteSettingsShortcut"
                    text: qsTr("Настроить ИИ")
                    visible: !!rewrite.service && !rewrite.available && !rewrite.working
                    onClicked: setup.start()
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: qsTr("Как изменить текст?")
            color: win.skin("#76203e", "ink"); font.bold: true
        }
        ScrollView {
            Layout.fillWidth: true; Layout.preferredHeight: 66; Layout.minimumHeight: 55
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            TextArea {
                id: instruction
                objectName: "rewriteInstruction"
                textFormat: TextEdit.PlainText
                placeholderText: qsTr("Например: сделай короче и теплее, сохрани даты и имена.")
                color: win.skin("#492437", "ink"); selectByMouse: true; wrapMode: TextEdit.Wrap
                background: Rectangle { color: win.skin("#fffaf6", "surface"); border.color: instruction.activeFocus ? win.skin("#b94969", "edge") : win.skin("#dfc4be", "edge"); radius: 6 }
                enabled: !rewrite.working
                Accessible.name: qsTr("Инструкция для ИИ")
            }
        }

        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 4
                Text {
                    Layout.fillWidth: true
                    text: qsTr("Исходный текст")
                    color: win.skin("#76203e", "ink"); font.bold: true
                }
                ScrollView {
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 58
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    TextArea {
                        objectName: "rewriteSource"
                        text: rewrite.original; readOnly: true
                        textFormat: TextEdit.PlainText
                        color: win.skin("#674153", "ink"); selectByMouse: true; wrapMode: TextEdit.Wrap
                        background: Rectangle { color: win.skin("#f5e1dc", "surface"); border.color: win.skin("#dfc4be", "edge"); radius: 6 }
                        Accessible.name: qsTr("Исходный текст")
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 4
                Text {
                    Layout.fillWidth: true
                    text: qsTr("Черновик")
                    color: win.skin("#76203e", "ink"); font.bold: true
                }
                ScrollView {
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 58
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    TextArea {
                        id: result
                        objectName: "rewriteDraft"
                        textFormat: TextEdit.PlainText
                        color: win.skin("#492437", "ink"); selectByMouse: true; wrapMode: TextEdit.Wrap
                        background: Rectangle { color: win.skin("#fffaf6", "surface"); border.color: result.activeFocus ? win.skin("#b94969", "edge") : win.skin("#dfc4be", "edge"); radius: 6 }
                        readOnly: rewrite.working
                        Accessible.name: qsTr("Черновик")
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: win.skin("#674153", "ink")
            text: rewrite.working ? qsTr("Ждём ответ. Исходный слой не изменён.")
                : instruction.text.length > rewrite.requestLimit || rewrite.original.length > rewrite.sourceLimit
                    ? qsTr("Слишком длинный текст или запрос. Укоротите его и попробуйте снова.")
                    : rewrite.contextNote.length ? rewrite.contextNote
                    : qsTr("Текст изменится только после применения черновика.")
        }

        RowLayout {
            Layout.fillWidth: true; spacing: 7
            StudioButton { text: qsTr("Закрыть"); onClicked: rewrite.close() }
            Item { Layout.fillWidth: true }
            StudioButton {
                id: generateButton
                objectName: "rewriteGenerate"
                text: rewrite.working ? qsTr("Отменить запрос") : qsTr("Переписать с ИИ")
                enabled: rewrite.working ||
                    (rewrite.available && rewrite.sameLayer && rewrite.original.trim().length > 0 &&
                     instruction.text.trim().length > 0 && instruction.text.length <= rewrite.requestLimit &&
                     rewrite.original.length <= rewrite.sourceLimit)
                onClicked: rewrite.working ? rewrite.service.cancel() : rewrite.generate()
            }
            StudioButton {
                objectName: "rewriteApply"
                kind: StudioButton.Primary
                text: qsTr("Применить к слою")
                enabled: !rewrite.working && rewrite.sameLayer && result.text !== rewrite.original && result.text.trim().length > 0
                onClicked: {
                    if (!rewrite.sameLayer) return
                    rewrite.applyText(result.text)
                    rewrite.close()
                }
            }
        }
    }
}

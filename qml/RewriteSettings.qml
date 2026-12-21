import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: panel
    objectName: "rewriteSettings"
    property var service: typeof rewriteService !== "undefined" ? rewriteService : null
    property bool hideModeChoice: false
    property bool inlineInstallProgress: true
    signal openInstallStorage()
    spacing: 7
    enabled: service && !service.busy

    component Hint: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        color: win.skin("#674153", "ink"); wrapMode: Text.Wrap
    }

    component Picker: StudioCombo {
        Layout.fillWidth: true
        motion: win.menuPreferences.motion
    }

    GeminiHelp {
        id: keyHelp
        parent: Overlay.overlay
    }
    readonly property bool local: !!service && service.mode === 1
    readonly property string localState: service ? service.localState : "unknown"
    readonly property bool localWork: localState === "checking" || localState === "pulling"

    function probeIfNeeded() {
        if (visible && local && localState === "unknown") service.checkLocal()
    }
    onVisibleChanged: probeIfNeeded()
    onLocalChanged: probeIfNeeded()

    component SettingInput: TextField {
        id: field
        Layout.fillWidth: true
        leftPadding: 10
        color: win.skin("#492437", "ink")
        background: Rectangle {
            implicitHeight: 34
            radius: 6
            color: win.skin("#fffaf6", "surface")
            border.width: field.activeFocus ? 2 : 1
            border.color: win.skin(field.activeFocus ? "#b94969" : "#dfc4be", "edge")
        }
    }

    Hint { visible: !panel.hideModeChoice; text: qsTr("Режим обработки"); font.bold: true }
    Picker {
        id: modePicker
        objectName: "rewriteMode"
        visible: !panel.hideModeChoice
        popupName: "rewriteModeMenu"
        optionNamePrefix: "rewriteModeOption-"
        enabled: !panel.localWork
        Layout.fillWidth: true
        model: [qsTr("Лёгкий · облако"), qsTr("Мощный · на устройстве")]
        currentIndex: panel.service ? panel.service.mode : 0
        onActivated: if (panel.service) panel.service.mode = currentIndex
        Accessible.name: qsTr("Режим обработки")
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6
        visible: !panel.local
        Hint { text: qsTr("Gemini 3.5 Flash-Lite. Только свой ключ из бесплатного проекта без биллинга. Ключ хранится в этой сессии, не в проекте.") }
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            SettingInput {
                id: keyField
            objectName: "rewriteSessionKey"
            Layout.fillWidth: true
            echoMode: TextInput.Password
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
            placeholderText: panel.service && panel.service.hasCloudKey
                ? qsTr("Ключ доступен в этой сессии") : qsTr("API-ключ Gemini")
            maximumLength: 256
            Accessible.name: qsTr("API-ключ Gemini")
                onAccepted: if (setKey.enabled) setKey.clicked()
            }
            StudioButton {
                objectName: "geminiHelpButton"
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                text: "ⓘ"
                Accessible.name: qsTr("Как получить ключ Gemini")
                ToolTip.visible: hovered
                ToolTip.text: Accessible.name
                onClicked: keyHelp.open()
            }
        }
        Flow {
            Layout.fillWidth: true
            Layout.preferredHeight: childrenRect.height
            spacing: 5
            StudioButton {
                id: setKey
                text: qsTr("Использовать в сессии")
                enabled: panel.service && !!keyField.text.trim()
                onClicked: {
                    if (panel.service.setSessionKey(keyField.text)) {
                        keyField.clear()
                        keyError.visible = false
                    } else keyError.visible = true
                }
            }
            StudioButton {
                text: qsTr("Убрать ключ")
                enabled: panel.service && panel.service.hasCloudKey
                onClicked: { panel.service.forgetSessionKey(); keyField.clear(); keyError.visible = false }
            }
        }
        Hint {
            id: keyError
            visible: false
            text: qsTr("Не похоже на ключ Gemini. Вставьте ключ из Google AI Studio.")
        }
        StudioCheck {
            objectName: "rewriteFreeConfirmation"
            Layout.fillWidth: true
            enabled: panel.service && panel.service.hasCloudKey
            checked: !!(panel.service && panel.service.unbilledConfirmed)
            text: qsTr("Мой проект без биллинга")
            onClicked: if (panel.service) panel.service.unbilledConfirmed = checked
        }
        Hint { text: qsTr("Текст и запрос отправляются в Google только после нажатия кнопки. Бесплатный тариф имеет лимиты; Google может использовать переданные данные для улучшения сервиса.") }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6
        visible: panel.local
        Hint { text: qsTr("Модель Ollama на этом устройстве") }
        Picker {
            id: modelPicker
            objectName: "rewriteLocalModel"
            optionNamePrefix: "rewriteModelOption-"
            popupName: "rewriteModelMenu"
            enabled: !panel.localWork
            Layout.fillWidth: true
            model: [qsTr("Qwen 2.5 · 0,5B · 398 МБ"), qsTr("Qwen 2.5 · 1,5B · 986 МБ")]
            currentIndex: panel.service ? panel.service.localSize : 0
            onActivated: if (panel.service) panel.service.localSize = currentIndex
            Accessible.name: qsTr("Локальная модель")
        }
        Hint {
            text: qsTr("На слабом компьютере начните с модели 0,5B. Для скачивания нужен интернет; после установки текст обрабатывается на этом компьютере.")
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: statusBody.implicitHeight + 16
            radius: 6
            color: win.skin("#fff1eb", "surface")
            border.color: win.skin("#e2bbb6", "edge")
            ColumnLayout {
                id: statusBody
                anchors.left: parent.left; anchors.right: parent.right
                anchors.top: parent.top; anchors.margins: 8
                spacing: 6

                Hint {
                    objectName: "localModelStatus"
                    font.bold: true
                    text: ({
                        unknown: qsTr("Проверьте, готова ли модель"),
                        checking: qsTr("Проверяем Ollama и модель…"),
                        unavailable: qsTr("Ollama не найдена или не запущена"),
                        missing: qsTr("Готово к установке модели"),
                        ready: qsTr("Модель установлена"),
                        pulling: qsTr("Устанавливаем модель"),
                        error: qsTr("Не удалось завершить установку")
                    })[panel.localState] || qsTr("Проверьте, готова ли модель")
                }
                Hint {
                    visible: text.length > 0
                    text: panel.service ? panel.service.localMessage : ""
                }
                AiInstallProgress {
                    objectName: "localModelProgress"
                    Layout.fillWidth: true
                    visible: panel.inlineInstallProgress && panel.localState === "pulling"
                    progress: panel.service ? panel.service.localProgress : -1
                    received: panel.service ? panel.service.localBytesReceived : 0
                    total: panel.service ? panel.service.localBytesTotal : 0
                    motion: win.menuPreferences.motion
                }
                Hint {
                    visible: panel.localState === "unavailable"
                    text: qsTr("Скачайте Ollama с официального сайта, установите и запустите её обычным способом. Затем вернитесь сюда и нажмите «Проверить снова».")
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.preferredHeight: childrenRect.height
                    spacing: 6
                    StudioButton {
                        objectName: "localModelInstall"
                        kind: StudioButton.Primary
                        text: qsTr("Установить модель")
                        visible: !!panel.service && panel.service.localCanInstall
                        onClicked: panel.service.installLocalModel()
                    }
                    StudioButton {
                        objectName: "ollamaDownload"
                        text: qsTr("Скачать Ollama ↗")
                        visible: panel.localState === "unavailable"
                        onClicked: Qt.openUrlExternally(Qt.platform.os === "windows"
                                                       ? "https://ollama.com/download/windows" : "https://ollama.com/download")
                    }
                    StudioButton {
                        objectName: "localModelCheck"
                        text: qsTr("Проверить снова")
                        visible: !panel.localWork
                        onClicked: panel.service.checkLocal()
                    }
                    StudioButton {
                        objectName: "localProgressToStorage"
                        text: qsTr("К загрузкам в хранилище")
                        visible: !panel.inlineInstallProgress && panel.service && panel.service.installPhase !== "idle"
                        onClicked: panel.openInstallStorage()
                    }
                    StudioButton {
                        objectName: "localModelCancel"
                        text: qsTr("Отменить установку")
                        visible: panel.inlineInstallProgress && panel.localState === "pulling"
                        onClicked: panel.service.cancelLocalInstall()
                    }
                }
            }
        }
        Hint { text: qsTr("TeapotGrid не отправляет исходный текст в облако в этом режиме.") }
    }
}

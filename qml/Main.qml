import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Native

ApplicationWindow {
    id: win
    visible: true
    width: 1240
    height: 780
    minimumWidth: 1000
    minimumHeight: 660
    title: "TeapotGrid"
    color: "#fff8ee"
    palette.highlight: "#c82250"
    palette.buttonText: "#391e2c"
    font.pixelSize: 14
    property bool editing: !!studio.project.slides
    property color berry: "#c82250"
    property color wine: "#711934"
    property color blush: "#fbe1df"
    property color line: "#e9cbc7"
    property color cream: "#fff9f0"
    property string serif: Qt.platform.os === "windows" ? "Georgia" : "DejaVu Serif"
    property var doc: studio.project
    property var bg: doc.assets || []
    property var drafts: doc.texts || []
    property int pos: doc.current === undefined ? -1 : doc.current
    property var slides: doc.slides || []
    property var slide: studio.composition.image ? studio.composition : ({
            layers: [],
            image: {
                w: 1,
                h: 1
            },
            dx: 0,
            dy: 0,
            zoom: 1
        })
    property var activeLayer: slide.layers[studio.selected] || ({
            text: "",
            color: "#391e2c",
            size: 84,
            x: 0.5,
            y: 0.2,
            width: .9
        })
    property bool grid: false
    readonly property bool importing: importer.visible
    Shortcut {
        sequence: "Ctrl+S"
        enabled: editing && !importing && studio.busy === ""
        onActivated: studio.saveSlide(pos < 0)
    }
    function thumb(asset) {
        return asset && asset.file ? studio.base + asset.file + ".256.png" : "";
    }
    function beginImport() {
        studio.reset();
        separate.checked = editing && !!doc.separateText
        titleInput.text = "";
        linkInput.text = "";
        importer.feedback = "";
        importer.linkState = "";
        importer.xResult = ""
        importer.open();
    }
    onClosing: close => {
        close.accepted = studio.busy === "" && studio.flush();
    }
    Loader {
        id: loader
        anchors.fill: parent
        source: editing ? "Editor.qml" : "Home.qml"
    }
    Native.FileDialog {
        id: picker
        fileMode: Native.FileDialog.OpenFiles
        nameFilters: ["Изображения (*.png *.jpg *.jpeg *.webp *.PNG *.JPG *.JPEG *.WEBP)"]
        onAccepted: studio.files(selectedFiles)
    }
    Dialog {
        id: importer
        objectName: "importDialog"
        width: Math.max(780, Math.min(930, Math.round(win.width*.72)))
        height: Math.min(622, win.height-32)
        property string feedback: ""
        property string linkState: ""
        property bool preparing: studio.busy !== ""
        property bool acceptingFeedback: false
        readonly property string sourceKind: studio.linkSource(linkInput.text)
        readonly property bool useX: sourceKind === "x"
        readonly property bool fileOnly: sourceKind.startsWith("local-")
        readonly property var sources: ({
            empty: "Пост или изображение", telegram: "Telegram", x: "X / Twitter",
            bluesky: "Bluesky", mastodon: "Mastodon", commons: "Wikimedia Commons",
            image: "Изображение", invalid: "Проверьте ссылку", unsupported: "Нужна ссылка на пост",
            "local-pinterest": "Pinterest", "local-instagram": "Instagram", "local-threads": "Threads",
            "local-reddit": "Reddit", "local-flickr": "Flickr", "local-vk": "ВКонтакте",
            "local-facebook": "Facebook", "local-tiktok": "TikTok"
        })
        property string xResult: ""
        function pasteLink() {
            const text=importUi.pastedText()
            if (!text || text.length>4096 || /[\r\n]/.test(text)) {
                feedback = !text ? "В буфере нет текста. Введённая ссылка сохранена." : "Скопируйте одну ссылку, до 4096 знаков."
                return
            }
            feedback=""
            linkState=""
            xResult=""
            linkInput.text=text
            linkInput.forceActiveFocus(Qt.MouseFocusReason)
            linkInput.cursorPosition=linkInput.text.length
        }
        function fetchPost() {
            if (preparing || fileOnly || !linkInput.text.trim()) return
            if (useX) {
                fetchButton.forceActiveFocus(Qt.TabFocusReason)
                return
            }
            feedback = ""
            linkState = "loading"
            studio.fetchLink(linkInput.text)
        }
        onClosed: {
            acceptingFeedback = false
            if (!preparing) studio.reset()
        }
        onOpened: {
            acceptingFeedback = true
            if (!editing) titleInput.forceActiveFocus()
            else fileButton.forceActiveFocus()
        }
        anchors.centerIn: parent
        modal: true
        title: editing ? "Дополнительный импорт" : "Новая карусель"
        closePolicy: Popup.NoAutoClose
        header: Rectangle {
            height: 45
            color: "transparent"
            Note {
                x: 16
                height: parent.height
                font.family: serif
                font.pixelSize: 21
                font.bold: true
                color: wine
                text: importer.title
            }
        }
        background: Rectangle {
            color: cream
            radius: 12
            border.color: line
        }
        ColumnLayout {
            anchors.fill: parent
            spacing: studio.post ? 8 : 12
            TextField {
                id: titleInput
                objectName: "titleInput"
                visible: !editing
                Layout.fillWidth: true
                placeholderText: "Название проекта"
                maximumLength: 70
                background: Rectangle {
                    color: "#fffdf9"; radius: 5
                    border.color: titleInput.activeFocus ? wine : line
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                ColumnLayout {
                    Layout.preferredWidth: 188
                    Layout.maximumWidth: 188
                    spacing: 4
                    Note {
                        Layout.fillWidth: true
                        text: "Локальные файлы"
                        font.bold: true
                        color: wine
                    }
                    Tag {
                        id: fileButton
                        objectName: "files"
                        Layout.fillWidth: true
                        text: "＋  Выбрать файлы"
                        onClicked: picker.open()
                    }
                }
                Rectangle { Layout.preferredHeight: 55; Layout.preferredWidth: 1; color: line }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Note {
                            text: "По ссылке"
                            font.bold: true
                            color: wine
                        }
                        Rectangle {
                            implicitHeight: 27
                            implicitWidth: sourceText.implicitWidth + 24
                            radius: 6
                            color: importer.useX ? "#362331" : "#f7e4e2"
                            Note {
                                id: sourceText
                                objectName: "detectedSource"
                                anchors.centerIn: parent
                                font.pixelSize: 13
                                font.bold: true
                                color: importer.useX ? cream : wine
                                text: importer.sources[importer.sourceKind] || "Проверьте ссылку"
                            }
                        }
                        Tag {
                            id: helpBadge
                            visible: importer.useX
                            objectName: "xBadge"
                            text: "Эксперимент   ?"
                            implicitHeight: 30
                            leftPadding: 3
                            rightPadding: 3
                            ink: "#811835"
                            Accessible.name: "Эксперимент. Как работает импорт из X"
                            background: Rectangle {
                                radius: 15
                                color: helpBadge.down ? "#eab5bd" : helpBadge.hovered ? "#ffced9" : "#fbe1df"
                                border.color: helpBadge.visualFocus ? wine : "#d7a3a9"
                                border.width: helpBadge.visualFocus ? 2 : 1
                            }
                            onClicked: xHelp.open()
                            Keys.onReturnPressed: xHelp.open()
                        }
                        Item { Layout.fillWidth: true }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        TextField {
                            id: linkInput
                            objectName: "linkInput"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 35
                            maximumLength: 4097
                            placeholderText: "Вставьте HTTPS-ссылку на пост или картинку"
                            inputMethodHints: Qt.ImhUrlCharactersOnly
                            onAccepted: importer.fetchPost()
                            onTextEdited: {
                                importer.feedback = ""
                                importer.linkState = ""
                            }
                            background: Rectangle {
                                color: "#fffdf9"; radius: 5
                                border.color: linkInput.activeFocus ? wine : line
                            }
                        }
                        Tag {
                            objectName: "pasteLink"
                            text: "Вставить"
                            enabled: !importer.preparing
                            onClicked: importer.pasteLink()
                            Keys.onReturnPressed: event => { if (!event.isAutoRepeat) importer.pasteLink() }
                        }
                        Tag {
                            id: fetchButton
                            objectName: "fetch"
                            visible: !importer.fileOnly
                            text: importer.useX ? "Импорт из X" : importer.linkState === "error" ? "Повторить" : "Загрузить"
                            hot: importer.useX
                            enabled: !importer.preparing && !!linkInput.text.trim()
                            onClicked: {
                                if (!importer.useX) return importer.fetchPost()
                                importer.feedback = ""
                                importer.linkState = "loading"
                                studio.importX(linkInput.text)
                            }
                            Keys.onReturnPressed: event => {
                                if (!event.isAutoRepeat && enabled) clicked()
                            }
                            Keys.onEnterPressed: event => {
                                if (!event.isAutoRepeat && enabled) clicked()
                            }
                        }
                    }
                }
            }
            Note {
                objectName: "linkSourceGuide"
                visible: !importer.useX && text.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: visible ? implicitHeight : 0
                wrapMode: Text.Wrap
                color: "#805769"
                font.pixelSize: 12
                text: importer.fileOnly
                    ? "По этой ссылке файлы не загружаются. Сохраните фото и добавьте его кнопкой «Выбрать файлы» слева."
                    : importer.sourceKind === "empty"
                        ? "Telegram, Bluesky, Mastodon, Wikimedia Commons, X и прямые ссылки на фото."
                        : importer.sourceKind === "mastodon" ? "Открытые посты на mastodon.social и mastodon.online."
                            : importer.sourceKind === "commons" ? "Ссылка на страницу одного файла JPEG, PNG или WebP."
                                : importer.sourceKind === "bluesky" ? "Фото и подпись из одного открытого поста." : ""
            }
            Rectangle {
                visible: importer.useX
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(51, warningText.implicitHeight + 12)
                radius: 6
                color: "#f9e4e1"
                Rectangle { width: 3; height: parent.height - 14; y: 7; color: berry; radius: 1 }
                Note {
                    id: warningText
                    objectName: "xWarning"
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    wrapMode: Text.Wrap
                    font.pixelSize: 13
                    color: "#63223a"
                    text: "По кнопке «Импорт из X» передадим ссылку без имени и параметров стороннему сервису FxEmbed.\nПри сбое попробуем vxTwitter. Приватные посты не поддерживаются. Импорт может не сработать."
                }
            }
            Rectangle {
                visible: importer.feedback !== "" || importer.linkState === "loaded"
                Layout.fillWidth: true
                Layout.preferredHeight: importFeedback.implicitHeight + 14
                radius: 5
                color: importer.feedback ? "#fae5e3" : "#f2e9dc"
                border.color: importer.feedback ? "#cc8b8e" : line
                Note {
                    id: importFeedback
                    objectName: "importFeedback"
                    anchors.fill: parent
                    anchors.margins: 7
                    wrapMode: Text.Wrap
                    text: importer.feedback || (importer.xResult ? importer.xResult : importer.sourceKind === "image" ? "Изображение добавлено в очередь. Распознавание запустится при импорте с включённым OCR." : "Пост загружен. Проверьте очередь перед добавлением.")
                    color: wine
                    font.pixelSize: 12
                }
            }
            ScrollView {
                visible: !!studio.post
                Layout.fillWidth: true
                Layout.preferredHeight: 57
                clip: true
                TextArea {
                    readOnly: true
                    wrapMode: Text.Wrap
                    selectByMouse: true
                    font.pixelSize: 12
                    text: "Подпись поста: " + studio.post
                    color: wine
                    background: Rectangle { radius: 5; color: "#f7e9e3" }
                }
            }
            ImportShelf {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 108
                onDropped: importer.feedback = ""
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                radius: 6
                color: separate.checked ? "#fbe1df" : "#f5e9e1"
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 10
                    spacing: 12
                    StudioCheck {
                        id: separate
                        objectName: "separate"
                        text: "Разделить текст и фон"
                        font.bold: true
                        onCheckedChanged: if (checked) ocr.checked = true
                    }
                    Text {
                        Layout.fillWidth: true
                        color: wine
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        text: "Очистим копию фона. Строки можно двигать и менять. Шрифт примерный. " +
                              (editing ? "Только для этой порции." : "Выбор запомнится в проекте.")
                    }
                }
            }
            RowLayout {
                StudioCheck {
                    id: ocr
                    enabled: !separate.checked
                    objectName: "ocr"
                    checked: true
                    text: "Распознать текст каждой картинки · RU / EN"
                    Layout.minimumWidth: 180
                    Layout.fillWidth: true
                }
                Tag {
                    text: "Отмена"
                    onClicked: importer.close()
                }
                Tag {
                    objectName: "commit"
                    hot: true
                    text: studio.pending.length ? ((editing ? "Добавить" : "Создать") + "  /  " + studio.pending.length)
                         : (editing && studio.post ? "Добавить текст" : "Создать")
                    enabled: !importer.preparing && (studio.pending.length > 0 || (editing && !!studio.post.trim()))
                    onClicked: {
                        importer.linkState = ""
                        importer.feedback = ""
                        studio.commit(titleInput.text, ocr.checked, separate.checked)
                    }
                }
            }
        }
    }
    Popup {
        id: xHelp
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(458, win.width - 40)
        padding: 21
        modal: true
        focus: true
        z: 60
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        onOpened: helpClose.forceActiveFocus(Qt.TabFocusReason)
        onClosed: helpBadge.forceActiveFocus(Qt.TabFocusReason)
        background: Rectangle { color: "#fff7ef"; radius: 10; border.color: "#d59a9d" }
        contentItem: ColumnLayout {
            spacing: 13
            Note {
                Layout.fillWidth: true
                text: "X    /    ЭКСПЕРИМЕНТ"
                color: berry
                font.bold: true
                font.pixelSize: 12
                font.letterSpacing: 1.4
            }
            Note {
                Layout.fillWidth: true
                text: "Импорт открытого поста"
                font.family: serif
                font.bold: true
                font.pixelSize: 21
                color: wine
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: line }
            Note {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Вставьте ссылку с x.com или twitter.com. Только после нажатия «Импорт из X» номер поста получит сторонний сервис FxEmbed. При техническом сбое попробуем vxTwitter. Фото загружаются с pbs.twimg.com."
            }
            Note {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Ключ и вход не нужны. Приватные и удалённые посты недоступны. При отказе в доступе запросы прекращаются."
            }
            Note {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: wine
                text: "Импорт может не сработать. Поддерживаются до четырёх отдельных фото. Если сервис недоступен, выберите локальные файлы."
            }
            Tag {
                id: helpClose
                objectName: "xHelpClose"
                Layout.alignment: Qt.AlignRight
                hot: true
                text: "Понятно"
                onClicked: xHelp.close()
            }
        }
    }
    Popup {
        id: progress
        anchors.centerIn: parent
        modal: true
        visible: studio.busy.length > 0
        closePolicy: Popup.NoAutoClose
        padding: 24
        z: 100
        background: Rectangle {
            color: cream
            radius: 10
        }
        contentItem: Note {
            text: studio.busy
            font.bold: true
        }
    }
    Popup {
        id: toast
        anchors.centerIn: parent
        z: 150
        padding: 20
        width: Math.min(700, win.width - 70)
        background: Rectangle {
            color: "#381d2c"
            radius: 8
        }
        contentItem: Note {
            text: studio.notice
            color: cream
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
        }
        Timer {
            id: hide
            interval: 4800
            onTriggered: toast.close()
        }
    }
    Connections {
        target: studio
        function onImported() {
            importer.acceptingFeedback = false
            importer.close();
        }
        function onImageRead() {
            importer.xResult = ""
            importer.linkState = "loaded"
            importer.feedback = ""
        }
        function onXRead(summary) {
            importer.xResult = summary
            importer.linkState = "loaded"
            importer.feedback = ""
        }
        function onPublicPostRead(summary) {
            importer.xResult = summary
            importer.linkState = "loaded"
            importer.feedback = ""
        }
        function onTelegramRead() {
            importer.xResult = ""
            importer.linkState = "loaded"
            importer.feedback = ""
        }
        function onMessage() {
            if (importer.visible && importer.acceptingFeedback) {
                if (importer.linkState === "loading")
                    importer.linkState = "error"
                importer.feedback = studio.notice
            } else {
                toast.open()
                hide.restart()
            }
        }
    }
}

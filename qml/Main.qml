import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Native
import QtCore as Core
import "NightPalette.js" as Night

ApplicationWindow {
    id: win
    readonly property string uiLanguage: typeof localeUi === "undefined" || !localeUi ? "ru" : localeUi.language
    readonly property var uiLanguages: typeof localeUi === "undefined" || !localeUi ? [] : localeUi.languages
    function chooseUiLanguage(code) {
        if (typeof localeUi !== "undefined" && localeUi && studio.busy === "")
            localeUi.language = code
    }
    visible: true
    width: 1240
    height: 780
    minimumWidth: 1000
    minimumHeight: 660
    title: "TeapotGrid"
    // Fullscreen is a window mode, independent of the editor's F9 panels.
    property bool restoreMaximizedAfterFullscreen: false
    function toggleFullscreen() {
        if (visibility === Window.FullScreen) {
            if (restoreMaximizedAfterFullscreen)
                showMaximized()
            else
                showNormal()
        } else {
            restoreMaximizedAfterFullscreen = visibility === Window.Maximized
            showFullScreen()
        }
    }
    Shortcut {
        objectName: "toggleFullscreenShortcut"
        sequence: "F11"
        context: Qt.ApplicationShortcut
        enabled: !projectTurn.held && !picker.visible && (!win.editing || !loader.item || !loader.item.nativeExportDialogOpen)
        autoRepeat: false
        onActivated: win.toggleFullscreen()
    }
    color: Night.color((typeof win !== "undefined" && win.night === true), "#fff8ee", "surface")
    palette.highlight: skin("#9e2857","material")
    palette.buttonText: skin("#391e2c","ink")
    palette.base: skin("#fffaf6","surface")
    palette.alternateBase: skin("#f5e1dc","surface")
    palette.window: skin("#fff8ee","surface")
    palette.button: skin("#f7e8e4","surface")
    palette.windowText: skin("#391e2c","ink")
    palette.text: skin("#492437","ink")
    palette.placeholderText: night ? "#a99cbd" : "#805e6d"
    palette.highlightedText: night ? "#fff0ff" : "#fff8ef"
    font.pixelSize: 14
    property bool editing: !!studio.project.slides
    property color berry: skin("#c82250","accent")
    property color wine: skin("#711934","ink")
    property color blush: skin("#fbe1df","surface")
    property color line: skin("#e9cbc7","edge")
    property color cream: "#fff9f0"
    readonly property color paper: skin("#fff9f0","surface")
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
        enabled: editing && !projectTurn.held && !importing && studio.busy === ""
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
    property alias menuPreferences: menuPrefs
    readonly property bool night: menuPrefs.darkMode
    readonly property bool themeChanging: mirrorTheme.held
    function skin(original, role) { return Night.color(night, original, role) }
    function setNightTheme(enabled) {
        if (enabled !== night && !themeChanging)
            mirrorTheme.start(enabled, menuPrefs.motion && !greeting)
    }
    MirrorThemeTransition {
        id: mirrorTheme
        objectName: "themeTransition"
        stained: menuPrefs.themeTransitionStyle === "stained"
        anchors.fill: parent
        onChange: enabled => menuPrefs.darkMode = enabled
    }
    readonly property bool wantStartup: menuPrefs.motion && !menuPrefs.skipStartup &&
        !(typeof teapotTestLaunch !== "undefined" && teapotTestLaunch)
    property bool menuLaunched: false
    property bool greeting: false
    Core.Settings {
        id: menuPrefs
        objectName: "teapotMenuPreferences"
        location: Core.StandardPaths.writableLocation(Core.StandardPaths.AppConfigLocation) + "/menu.ini"
        category: "Home"
        property bool motion: true
        property bool dense: false
        property bool skipStartup: false
        property bool darkMode: false
        property string projectTransition: "wind"
        property string themeTransitionStyle: "gradient"
    }
    Component.onCompleted: {
        greeting = wantStartup
        screenEditing = editing
        menuLaunched = true
    }
    property bool screenEditing: false
    property bool newProjectCrossing: false
    property var projectView: null
    property var nextProjectAction: null
    readonly property bool projectTransitionActive: projectTurn.held
    readonly property bool canAnimateProject: menuPrefs.motion && !greeting && !themeChanging
    function projectCardBounds(card) {
        if (!card || card.width < 8 || card.height < 8 || loader.width <= 0 || loader.height <= 0)
            return null
        const at = card.mapToItem(loader, 0, 0)
        return Qt.rect(at.x / loader.width, at.y / loader.height,
                       card.width / loader.width, card.height / loader.height)
    }
    function openProjectCard(project, card, done, folder) {
        if (projectTurn.held || studio.busy !== "") return
        projectView = {id: project.id, done: done, folder: folder, card: projectCardBounds(card)}
        if (!canAnimateProject) { studio.open(project.id); return }
        nextProjectAction = () => studio.open(project.id)
        projectTurn.start(false, projectView.card)
    }
    function backToProjects() {
        if (projectTurn.held || studio.busy !== "" || !studio.flush()) return
        if (!canAnimateProject) {
            studio.home()
            if (!editing && loader.item && projectView) loader.item.restoreProjectCard(projectView)
            return
        }
        nextProjectAction = () => studio.home()
        projectTurn.start(true, projectView ? projectView.card : null)
    }
    function setProjectReturnTarget() {
        if (!projectTurn.held || !projectTurn.returning || win.editing || !loader.item || !win.projectView)
            return false
        if (typeof loader.item.restoreProjectCard !== "function") return false
        const card = loader.item.restoreProjectCard(win.projectView)
        const bounds = projectCardBounds(card)
        if (!bounds) return false
        projectTurn.targetCard = bounds
        return true
    }
    onEditingChanged: {
        if (!projectTurn.held && !newProjectCrossing) screenEditing = editing
    }
    Item {
        anchors.fill: parent
        clip: true
        Item {
            id: projectScene
            width: parent.width; height: parent.height
            x: projectTurn.cameraX; y: projectTurn.cameraY
            scale: projectTurn.cameraZoom
            transformOrigin: Item.TopLeft
            Loader {
                id: loader
                anchors.fill: parent
                active: win.menuLaunched
                asynchronous: (win.greeting && !win.screenEditing) || win.projectTransitionActive
                onLoaded: if (win.projectTransitionActive && projectTurn.returning)
                              win.setProjectReturnTarget()
                enabled: !win.greeting
                source: win.screenEditing ? "Editor.qml" : "Home.qml"
            }
        }
    }
    readonly property Item projectTurn: menuPrefs.projectTransition === "door" ? doorTurn : windTurn
    function swapProjectPage(which) {
        const job = win.nextProjectAction
        win.nextProjectAction = null
        if (job) job()
        win.screenEditing = win.editing
        which.forceActiveFocus(Qt.OtherFocusReason)
        if (which.returning && !win.setProjectReturnTarget())
            Qt.callLater(win.setProjectReturnTarget)
    }
    function finishProjectTransition() {
        if (!loader.item) return
        if (win.screenEditing) loader.item.restoreNavigationFocus()
        else loader.item.forceActiveFocus(Qt.OtherFocusReason)
    }
    ProjectCardTransition {
        id: doorTurn
        anchors.fill: parent
        pageReady: loader.status === Loader.Ready || loader.status === Loader.Error
        libraryVisible: !win.screenEditing
        onSwapPage: win.swapProjectPage(doorTurn)
        onFinished: win.finishProjectTransition()
    }
    WindProjectTransition {
        id: windTurn
        anchors.fill: parent
        pageReady: loader.status === Loader.Ready || loader.status === Loader.Error
        libraryVisible: !win.screenEditing
        onSwapPage: win.swapProjectPage(windTurn)
        onFinished: win.finishProjectTransition()
    }
    Shortcut {
        sequence: "Esc"
        enabled: win.greeting && splashLoader.item !== null
        onActivated: splashLoader.item.skip()
    }
    Loader {
        id: splashLoader
        anchors.fill: parent
        z: 1000
        active: win.greeting || loader.status === Loader.Error
        sourceComponent: StartupSplash {
            nightMode: win.night === true
            ready: loader.status === Loader.Ready
            failed: loader.status === Loader.Error
            onFinished: {
                win.greeting = false
                if (loader.item) loader.item.forceActiveFocus(Qt.OtherFocusReason)
            }
            onQuitRequested: win.close()
        }
    }
    Native.FileDialog {
        id: picker
        fileMode: Native.FileDialog.OpenFiles
        nameFilters: [qsTr("Изображения (*.png *.jpg *.jpeg *.webp *.PNG *.JPG *.JPEG *.WEBP)")]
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
            empty: qsTr("Пост или изображение"), telegram: "Telegram", x: "X / Twitter",
            bluesky: "Bluesky", mastodon: "Mastodon", commons: "Wikimedia Commons",
            image: qsTr("Изображение"), invalid: qsTr("Проверьте ссылку"), unsupported: qsTr("Нужна ссылка на пост"),
            "local-pinterest": "Pinterest", "local-instagram": "Instagram", "local-threads": "Threads",
            "local-reddit": "Reddit", "local-flickr": "Flickr", "local-vk": qsTr("ВКонтакте"),
            "local-facebook": "Facebook", "local-tiktok": "TikTok"
        })
        property string xResult: ""
        function pasteLink() {
            const text=importUi.pastedText()
            if (!text || text.length>4096 || /[\r\n]/.test(text)) {
                feedback = !text ? qsTr("В буфере нет текста. Введённая ссылка сохранена.") : qsTr("Скопируйте одну ссылку, до 4096 знаков.")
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
            if (win.newProjectCrossing && !win.editing) win.newProjectCrossing = false
        }
        onOpened: {
            acceptingFeedback = true
            if (!editing) titleInput.forceActiveFocus()
            else fileButton.forceActiveFocus()
        }
        anchors.centerIn: parent
        modal: true
        title: editing ? qsTr("Дополнительный импорт") : qsTr("Новая карусель")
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
            color: paper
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
                placeholderText: qsTr("Название проекта")
                maximumLength: 70
                background: Rectangle {
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#fffdf9", "surface"); radius: 5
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
                        text: qsTr("Локальные файлы")
                        font.bold: true
                        color: wine
                    }
                    Tag {
                        id: fileButton
                        objectName: "files"
                        Layout.fillWidth: true
                        text: qsTr("＋  Выбрать файлы")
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
                            text: qsTr("По ссылке")
                            font.bold: true
                            color: wine
                        }
                        Rectangle {
                            implicitHeight: 27
                            implicitWidth: sourceText.implicitWidth + 24
                            radius: 6
                            color: importer.useX ? Night.color((typeof win !== "undefined" && win.night === true), "#362331", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#f7e4e2", "surface")
                            Note {
                                id: sourceText
                                objectName: "detectedSource"
                                anchors.centerIn: parent
                                font.pixelSize: 13
                                font.bold: true
                                color: importer.useX ? cream : wine
                                text: importer.sources[importer.sourceKind] || qsTr("Проверьте ссылку")
                            }
                        }
                        Tag {
                            id: helpBadge
                            visible: importer.useX
                            objectName: "xBadge"
                            text: qsTr("Эксперимент   ?")
                            implicitHeight: 30
                            leftPadding: 3
                            rightPadding: 3
                            ink: Night.color((typeof win !== "undefined" && win.night === true), "#811835", "ink")
                            Accessible.name: qsTr("Эксперимент. Как работает импорт из X")
                            background: Rectangle {
                                radius: 15
                                color: helpBadge.down ? Night.color((typeof win !== "undefined" && win.night === true), "#eab5bd", "surface") : helpBadge.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#ffced9", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#fbe1df", "surface")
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
                            placeholderText: qsTr("Вставьте HTTPS-ссылку на пост или картинку")
                            inputMethodHints: Qt.ImhUrlCharactersOnly
                            onAccepted: importer.fetchPost()
                            onTextEdited: {
                                importer.feedback = ""
                                importer.linkState = ""
                            }
                            background: Rectangle {
                                color: Night.color((typeof win !== "undefined" && win.night === true), "#fffdf9", "surface"); radius: 5
                                border.color: linkInput.activeFocus ? wine : line
                            }
                        }
                        Tag {
                            objectName: "pasteLink"
                            text: qsTr("Вставить")
                            enabled: !importer.preparing
                            onClicked: importer.pasteLink()
                            Keys.onReturnPressed: event => { if (!event.isAutoRepeat) importer.pasteLink() }
                        }
                        Tag {
                            id: fetchButton
                            objectName: "fetch"
                            visible: !importer.fileOnly
                            text: importer.useX ? qsTr("Импорт из X") : importer.linkState === "error" ? qsTr("Повторить") : qsTr("Загрузить")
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
                color: Night.color((typeof win !== "undefined" && win.night === true), "#805769", "ink")
                font.pixelSize: 12
                text: importer.fileOnly
                    ? qsTr("По этой ссылке файлы не загружаются. Сохраните фото и добавьте его кнопкой «Выбрать файлы» слева.")
                    : importer.sourceKind === "empty"
                        ? qsTr("Telegram, Bluesky, Mastodon, Wikimedia Commons, X и прямые ссылки на фото.")
                        : importer.sourceKind === "mastodon" ? qsTr("Открытые посты на mastodon.social и mastodon.online.")
                            : importer.sourceKind === "commons" ? qsTr("Ссылка на страницу одного файла JPEG, PNG или WebP.")
                                : importer.sourceKind === "bluesky" ? qsTr("Фото и подпись из одного открытого поста.") : ""
            }
            Rectangle {
                visible: importer.useX
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(51, warningText.implicitHeight + 12)
                radius: 6
                color: Night.color((typeof win !== "undefined" && win.night === true), "#f9e4e1", "surface")
                Rectangle { width: 3; height: parent.height - 14; y: 7; color: berry; radius: 1 }
                Note {
                    id: warningText
                    objectName: "xWarning"
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    wrapMode: Text.Wrap
                    font.pixelSize: 13
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#63223a", "ink")
                    text: qsTr("По кнопке «Импорт из X» передадим ссылку без имени и параметров стороннему сервису FxEmbed.\nПри сбое попробуем vxTwitter. Приватные посты не поддерживаются. Импорт может не сработать.")
                }
            }
            Rectangle {
                visible: importer.feedback !== "" || importer.linkState === "loaded"
                Layout.fillWidth: true
                Layout.preferredHeight: importFeedback.implicitHeight + 14
                radius: 5
                color: importer.feedback ? Night.color((typeof win !== "undefined" && win.night === true), "#fae5e3", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#f2e9dc", "surface")
                border.color: importer.feedback ? Night.color((typeof win !== "undefined" && win.night === true), "#cc8b8e", "edge") : line
                Note {
                    id: importFeedback
                    objectName: "importFeedback"
                    anchors.fill: parent
                    anchors.margins: 7
                    wrapMode: Text.Wrap
                    text: importer.feedback || (importer.xResult ? importer.xResult : importer.sourceKind === "image" ? qsTr("Изображение добавлено в очередь. Распознавание запустится при импорте с включённым OCR.") : qsTr("Пост загружен. Проверьте очередь перед добавлением."))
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
                    text: qsTr("Подпись поста: ") + studio.post
                    color: wine
                    background: Rectangle { radius: 5; color: Night.color((typeof win !== "undefined" && win.night === true), "#f7e9e3", "surface") }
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
                color: separate.checked ? Night.color((typeof win !== "undefined" && win.night === true), "#fbe1df", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#f5e9e1", "surface")
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 10
                    spacing: 12
                    StudioCheck {
                        id: separate
                        objectName: "separate"
                        text: qsTr("Разделить текст и фон")
                        font.bold: true
                        onCheckedChanged: if (checked) ocr.checked = true
                    }
                    Text {
                        Layout.fillWidth: true
                        color: wine
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        text: qsTr("Очистим копию фона. Строки можно двигать и менять. Шрифт примерный. ") +
                              (editing ? qsTr("Только для этой порции.") : qsTr("Выбор запомнится в проекте."))
                    }
                }
            }
            RowLayout {
                StudioCheck {
                    id: ocr
                    enabled: !separate.checked
                    objectName: "ocr"
                    checked: true
                    text: qsTr("Распознать текст каждой картинки · RU / EN")
                    Layout.minimumWidth: 180
                    Layout.fillWidth: true
                }
                Tag {
                    text: qsTr("Отмена")
                    onClicked: importer.close()
                }
                Tag {
                    objectName: "commit"
                    hot: true
                    text: studio.pending.length ? ((editing ? qsTr("Добавить") : qsTr("Создать")) + "  /  " + studio.pending.length)
                         : (editing && studio.post ? qsTr("Добавить текст") : qsTr("Создать"))
                    enabled: !importer.preparing && (studio.pending.length > 0 || (editing && !!studio.post.trim()))
                    onClicked: {
                        importer.linkState = ""
                        importer.feedback = ""
                        win.newProjectCrossing = !editing && win.canAnimateProject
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
        background: Rectangle { color: Night.color((typeof win !== "undefined" && win.night === true), "#fff7ef", "surface"); radius: 10; border.color: Night.color((typeof win !== "undefined" && win.night === true), "#d59a9d", "edge") }
        contentItem: ColumnLayout {
            spacing: 13
            Note {
                Layout.fillWidth: true
                text: qsTr("X    /    ЭКСПЕРИМЕНТ")
                color: berry
                font.bold: true
                font.pixelSize: 12
                font.letterSpacing: 1.4
            }
            Note {
                Layout.fillWidth: true
                text: qsTr("Импорт открытого поста")
                font.family: serif
                font.bold: true
                font.pixelSize: 21
                color: wine
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: line }
            Note {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: qsTr("Вставьте ссылку с x.com или twitter.com. Только после нажатия «Импорт из X» номер поста получит сторонний сервис FxEmbed. При техническом сбое попробуем vxTwitter. Фото загружаются с pbs.twimg.com.")
            }
            Note {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: qsTr("Ключ и вход не нужны. Приватные и удалённые посты недоступны. При отказе в доступе запросы прекращаются.")
            }
            Note {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: wine
                text: qsTr("Импорт может не сработать. Поддерживаются до четырёх отдельных фото. Если сервис недоступен, выберите локальные файлы.")
            }
            Tag {
                id: helpClose
                objectName: "xHelpClose"
                Layout.alignment: Qt.AlignRight
                hot: true
                text: qsTr("Понятно")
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
            color: paper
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
            color: Night.color((typeof win !== "undefined" && win.night === true), "#381d2c", "surface")
            radius: 8
        }
        contentItem: Note {
            text: studio.notice
            color: skin("#fff9f0", "ink")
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
            if (win.newProjectCrossing && win.editing) {
                win.newProjectCrossing = false
                const pathParts = studio.base.split("/").filter(Boolean)
                win.projectView = {id: pathParts[pathParts.length-1], done: !!win.doc.done, folder: "*"}
                projectTurn.start()
            }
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

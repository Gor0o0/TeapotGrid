import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "NightPalette.js" as Night

FocusScope {
    id: root
    focus: true
    objectName: "catalogHome"
    property bool done: false
    property string filter: "*"
    property var projects: studio.catalog.filter(m => m.done === done && (filter === "*" || filter === m.folder))
    property Item currentDrawer: null
    function dismissActions(restoreFocus) {
        const old = currentDrawer
        currentDrawer = null
        if (old) old.dismiss(restoreFocus, false)
    }
    function openActions(drawer, keyboard) {
        if (currentDrawer === drawer) return
        if (currentDrawer && currentDrawer !== drawer)
            currentDrawer.dismiss(false, true)
        currentDrawer = drawer
        drawer.showActions(keyboard)
    }
    // Observe the tap passively so the item under it still receives its click.
    TapHandler {
        property Item outsideCard: null
        onPressedChanged: {
            if (!pressed) return
            outsideCard = null
            const d = root.currentDrawer
            if (!d || !d.item || d.item.picking) return
            if (!d.card.contains(d.card.mapFromItem(root, point.position))) outsideCard = d
        }
        onTapped: {
            if (outsideCard && outsideCard === root.currentDrawer) root.dismissActions(false)
            outsideCard = null
        }
    }
    onProjectsChanged: if (currentDrawer) dismissActions(false)
    function editFolder(old) {
        dismissActions(false)
        folderName.text = old;
        folderBox.original = old;
        folderBox.open();
    }
    Dialog {
        id: folderBox
        property string original: ""
        anchors.centerIn: parent
        modal: true
        title: original ? qsTr("Изменить папку") : qsTr("Создать папку")
        Column {
            spacing: 12
            TextField {
                id: folderName
                objectName: "folderName"
                width: 285
                placeholderText: qsTr("Название папки")
                maximumLength: 50
            }
            Tag {
                hot: true
                objectName: "saveFolder"
                text: qsTr("Сохранить")
                enabled: folderName.text.trim().length > 0
                onClicked: {
                    studio.folder(folderBox.original, folderName.text);
                    filter = "*";
                    folderBox.close();
                }
            }
            Tag {
                visible: !!folderBox.original
                objectName: "deleteFolder"
                text: qsTr("Удалить папку, оставить проекты")
                onClicked: {
                    studio.folder(folderBox.original, "");
                    filter = "*";
                    folderBox.close();
                }
            }
        }
    }
    Popup {
        id: exitConfirm
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(390, parent.width - 32)
        padding: 22
        modal: true
        focus: true
        z: 60
        closePolicy: pendingAction === 0 ? Popup.CloseOnEscape | Popup.CloseOnPressOutside : Popup.NoAutoClose
        property int pendingAction: 0
        function animateAction(action) {
            if (pendingAction !== 0) return;
            pendingAction = action;
            pocketWatch.wind(action === 2);
        }
        function finishAction() {
            const action = pendingAction;
            if (action === 1) {
                close();
            } else if (action === 2 && !win.close()) {
                closeFeedback.text = studio.busy !== "" ? qsTr("Подождите окончания текущей операции.") : qsTr("Не удалось сохранить изменения. TeapotGrid остаётся открытым.");
            }
            pendingAction = 0;
        }
        readonly property var phrases: [qsTr("На сегодня всё?"), qsTr("Закончим чаепитие?"),
                                        qsTr("Сделаем паузу?"), qsTr("Оставим чайник остывать?"),
                                        qsTr("Оставим чашки на столе?"), qsTr("Заглянем позже?")]
        property var remaining: []
        property string phrase: ""
        function nextPhrase() {
            const fresh = remaining.length === 0;
            const pool = fresh ? phrases.slice() : remaining.slice();
            const choices = fresh ? pool.filter(item => item !== phrase) : pool;
            phrase = choices[Math.floor(Math.random() * choices.length)];
            pool.splice(pool.indexOf(phrase), 1);
            remaining = pool;
        }
        onAboutToShow: {
            closeFeedback.text = "";
            nextPhrase();
        }
        onOpened: stay.forceActiveFocus(Qt.TabFocusReason)
        onClosed: {
            pocketWatch.reset();
            pendingAction = 0;
            if (wheel.active === 4)
                wheel.turn += wheel.wrap(root.shown - wheel.active);
            root.forceActiveFocus();
        }
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: prefs.motion ? 140 : 0 }
            NumberAnimation { property: "scale"; from: .97; to: 1; duration: prefs.motion ? 170 : 0; easing.type: Easing.OutCubic }
        }
        Overlay.modal: Rectangle { color: Night.color((typeof win !== "undefined" && win.night === true), "#57412738", "surface") }
        background: Rectangle {
            color: Night.color((typeof win !== "undefined" && win.night === true), "#fff8ef", "surface")
            border.color: Night.color((typeof win !== "undefined" && win.night === true), "#b46f77", "edge")
            radius: 11
            Rectangle {
                anchors.fill: parent
                anchors.margins: 5
                color: "transparent"
                border.color: Night.color((typeof win !== "undefined" && win.night === true), "#e5ba95", "edge")
                radius: 7
            }
        }
        ExitWatch {
            nightMode: win.night
            id: pocketWatch
            objectName: "exitWatch"
            parent: exitConfirm.background
            anchors.top: parent.top
            anchors.topMargin: -26
            x: parent.width - 62
            z: 2
            running: exitConfirm.opened
            motionAllowed: prefs.motion
            onFinished: exitConfirm.finishAction()
        }
        contentItem: ColumnLayout {
            objectName: "exitPrompt"
            spacing: 9
            Note {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "◆"
                color: Night.color((typeof win !== "undefined" && win.night === true), "#ad3d58", "ink")
                font.pixelSize: 13
                Accessible.ignored: true
            }
            Note {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                objectName: "exitPhrase"
                wrapMode: Text.Wrap
                text: exitConfirm.phrase
                font.family: serif
                font.pixelSize: 24
                font.bold: true
                color: wine
            }
            Note {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: qsTr("Сохранённые проекты останутся в библиотеке.")
                color: Night.color((typeof win !== "undefined" && win.night === true), "#754659", "ink")
            }
            Note {
                id: closeFeedback
                visible: text.length > 0
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                color: wine
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                spacing: 8
                Tag {
                    id: stay
                    objectName: "stayInApp"
                    text: qsTr("Остаться")
                    Layout.minimumWidth: 105
                    enabled: exitConfirm.pendingAction === 0
                    opacity: 1
                    onClicked: exitConfirm.animateAction(1)
                }
                Tag {
                    objectName: "confirmPage"
                    text: qsTr("Выйти")
                    hot: true
                    Layout.minimumWidth: 105
                    enabled: exitConfirm.pendingAction === 0
                    opacity: 1
                    onClicked: exitConfirm.animateAction(2)
                }
            }
        }
    }
    readonly property var prefs: win.menuPreferences
    Connections {
        target: win
        function onActiveFocusItemChanged() {
            const targetItem = win.activeFocusItem;
            if (targetItem && targetItem !== root && !wheel.isButton(targetItem))
                wheel.keyMode = false;
        }
    }
    readonly property int page: wheel.active
    readonly property bool expanded: wheel.extended
    property int shown: 1
    function choose(n) {
        if (n === 0)
            win.beginImport();
        else if (n === 4 && !exitConfirm.visible)
            exitConfirm.open();
    }
    Component.onCompleted: forceActiveFocus()
    Keys.onPressed: e => {
        if (win.projectTransitionActive || folderBox.visible || importer.visible || exitConfirm.visible)
            return;
        if (e.key === Qt.Key_Escape && currentDrawer) {
            dismissActions(true)
            e.accepted = true
            return
        }
        if (e.key === Qt.Key_Down || e.key === Qt.Key_Up) {
            root.forceActiveFocus();
            wheel.go(e.key === Qt.Key_Down ? 1 : -1, true);
            e.accepted = true;
        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
            if (!root.activeFocus || win.activeFocusItem !== root)
                return;
            wheel.keyMode = true;
            wheel.confirm();
            e.accepted = true;
        } else if (e.key === Qt.Key_Escape) {
            wheel.turn += wheel.wrap(1 - wheel.active);
            wheel.keyMode = false;
            e.accepted = true;
        }
    }
    onPageChanged: {
        if (page === 4 || page === shown)
            return;
        dismissActions(false)
        if (!prefs.motion) {
            flip.stop();
            shown = page;
            body.progress = 1;
        } else
            flip.restart();
    }
    SequentialAnimation {
        id: flip
        NumberAnimation {
            target: body
            property: "progress"
            to: 0
            duration: 90
            easing.type: Easing.InQuad
        }
        ScriptAction {
            script: if (wheel.active !== 4) root.shown = wheel.active
        }
        NumberAnimation {
            target: body
            property: "progress"
            to: 1
            duration: 215
            easing.type: Easing.OutCubic
        }
    }
    function slidesText(n) {
        if (win.uiLanguage === "en") return n + " " + (n === 1 ? "slide" : "slides");
        let k = n % 100;
        return n + " " + (k >= 11 && k <= 14 ? qsTr("слайдов") : n % 10 === 1 ? qsTr("слайд") : n % 10 >= 2 && n % 10 <= 4 ? qsTr("слайда") : qsTr("слайдов"));
    }

    function restoreProjectCard(previous) {
        if (!previous) return null
        done = !!previous.done
        filter = previous.folder || "*"
        cards.forceLayout()
        const index = projects.findIndex(project => project.id === previous.id)
        if (index < 0) return null
        cards.positionViewAtIndex(index, GridView.Contain)
        cards.forceLayout()
        const tile = cards.itemAtIndex(index)
        return tile ? tile.transitionCard : null
    }
    function setStatus(value) {
        if (done !== value) {
            done = value;
            cards.positionViewAtBeginning();
            if (prefs.motion)
                reveal.restart();
        }
    }
    function setFolder(value) {
        if (filter !== value) {
            filter = value;
            cards.positionViewAtBeginning();
            if (prefs.motion)
                reveal.restart();
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Night.color((typeof win !== "undefined" && win.night === true), "#ffe4e4", "surface")
            }
            GradientStop {
                position: .54
                color: Night.color((typeof win !== "undefined" && win.night === true), "#fff0e8", "surface")
            }
            GradientStop {
                position: 1
                color: Night.color((typeof win !== "undefined" && win.night === true), "#ffd9d8", "surface")
            }
        }
    }
    Rectangle {
        id: rail
        objectName: "railBackground"
        x: 0
        y: 30
        width: root.railWidth
        height: parent.height - 60
        gradient: Gradient {
            GradientStop { position: 0; color: Night.color((typeof win !== "undefined" && win.night === true), "#fff2e4", "surface") }
            GradientStop { position: .52; color: Night.color((typeof win !== "undefined" && win.night === true), "#f7e6df", "surface") }
            GradientStop { position: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#ead3dc", "surface") }
        }
        Image {
            anchors.fill: parent
            source: ((typeof win !== "undefined" && win.night === true) ? "RailPatternNight.svg" : "RailPattern.svg")
            fillMode: Image.Tile
            opacity: .84
        }
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: 6
            width: 1
            color: Night.color((typeof win !== "undefined" && win.night === true), "#b78383", "surface")
            opacity: .52
        }
    }
    Repeater {
        model: 2
        Image {
            width: root.width
            height: 35
            source: ((typeof win !== "undefined" && win.night === true) ? "LaceNight.svg" : "Lace.svg")
            fillMode: Image.TileHorizontally
            y: index ? root.height - height : 0
            rotation: index ? 180 : 0
        }
    }
    Rectangle {
        width: 152
        height: 152
        rotation: 45
        x: -74
        y: -83
        color: Night.color((typeof win !== "undefined" && win.night === true), "#392332", "surface")
    }
    Rectangle {
        width: 202
        height: 202
        rotation: 45
        x: parent.width - 109
        y: parent.height - 111
        color: Night.color((typeof win !== "undefined" && win.night === true), "#392332", "surface")
    }
    Image {
        source: ((typeof win !== "undefined" && win.night === true) ? "CardsNight.svg" : "Cards.svg")
        width: 144
        height: 132
        rotation: 22
        x: parent.width - 108
        y: parent.height - 87
    }
    readonly property real railWidth: Math.max(108, Math.min(150, width * .108))
    Rectangle {
        id: wallWash
        objectName: "wheelWallWash"
        z: 4
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.railWidth + Math.min(root.width * .225, 310) * wheel.reach
        opacity: .97 * wheel.reach
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Night.color((typeof win !== "undefined" && win.night === true), "#bc8d274f", "surface") }
            GradientStop { position: .27; color: Night.color((typeof win !== "undefined" && win.night === true), "#9bb94371", "surface") }
            GradientStop { position: .57; color: Night.color((typeof win !== "undefined" && win.night === true), "#65bc547d", "surface") }
            GradientStop { position: .83; color: Night.color((typeof win !== "undefined" && win.night === true), "#2bb45c84", "surface") }
            GradientStop { position: 1; color: Night.color((typeof win !== "undefined" && win.night === true), "#00b45c84", "surface") }
        }
        Image {
            objectName: "wheelWallFiligree"
            anchors.fill: parent
            source: ((typeof win !== "undefined" && win.night === true) ? "WallFiligreeNight.svg" : "WallFiligree.svg")
            sourceSize: Qt.size(460, 768)
            fillMode: Image.Stretch
        }
    }
    // Roll while sliding, then settle the gold markers by seven degrees.
    // Using the same phase on the way back also makes reversals continuous.
    readonly property real rollPhase: wheel.cornerPhase
    readonly property real transmission: !wheel.animate ? 0
        : rollPhase < .70 ? 115 * (1 - Math.pow(1 - rollPhase / .70, 2))
        : 108 + 7 * Math.pow((1 - rollPhase) / .30, 2)
    readonly property real cornerScale: Math.min(1, railWidth / 135, height / 750)

    // These are decorative only. Their z puts them in front of the cards and cup.
    Item {
        id: upperDrive
        objectName: "upperDrive"
        z: 5.5
        // The extra clearance covers even the rotated square bounding boxes.
        x: -(width + 20) * scale * (1 - wheel.cornerReach)
        width: 120
        height: 105
        transformOrigin: Item.TopLeft
        scale: root.cornerScale
        CornerDial {
            id: upper
            objectName: "topDrive"
            x: 41
            y: 25
            width: 78
            rotation: -root.transmission
        }
        CornerDial {
            objectName: "topFollower"
            x: -4
            y: 6
            width: 54
            rotation: 38 - upper.rotation * upper.width / width
        }
    }
    Item {
        id: lowerDrive
        objectName: "lowerDrive"
        z: 5.5
        // The extra clearance covers even the rotated square bounding boxes.
        x: -(width + 20) * scale * (1 - wheel.cornerReach)
        width: 135
        height: 150
        anchors.bottom: parent.bottom
        transformOrigin: Item.BottomLeft
        scale: root.cornerScale
        CornerDial {
            id: lower
            objectName: "bottomDrive"
            x: -26
            y: 7
            width: 92
            rotation: 17 + upper.rotation * upper.width / width
        }
        CornerDial {
            id: lowerMate
            objectName: "bottomFollower"
            x: 35
            y: 83
            width: 60
            rotation: -24 - lower.rotation * lower.width / width
        }
        CornerDial {
            objectName: "bottomTip"
            x: 93
            y: 82
            width: 38
            rotation: 62 - lowerMate.rotation * lowerMate.width / width
        }
    }
    Column {
        x: 10
        y: 106
        width: root.railWidth - 20
        spacing: 5
        z: 6
        Note {
            text: "TeapotGrid"
            font.family: serif
            font.bold: true
            font.pixelSize: Math.min(18, Math.floor(parent.width / 6.8))
            anchors.horizontalCenter: parent.horizontalCenter
            color: wine
        }
        Note {
            text: "♠   ♥   ♦   ♣"
            font.family: Qt.platform.os === "windows" ? "Segoe UI Symbol" : "DejaVu Sans"
            color: Night.color((typeof win !== "undefined" && win.night === true), "#aa2145", "ink")
            font.pixelSize: 13
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }
    MenuWheel {
        id: wheel
        objectName: "menuDial"
        width: Math.min(480, root.width * .355, root.height * .64)
        height: parent.height
        railWidth: root.railWidth
        z: 5
        animate: prefs.motion
        onChosen: n => root.choose(n)
    }
    Rectangle {
        id: sheet
        x: root.railWidth
        y: 35
        width: parent.width - x - 35
        height: parent.height - 70
        color: Night.color((typeof win !== "undefined" && win.night === true), "#fff9f1", "surface")
        radius: 15
        border.color: Night.color((typeof win !== "undefined" && win.night === true), "#a96c68", "edge")
        border.width: 1
        Image {
            objectName: "authorHall"
            anchors.fill: parent
            anchors.margins: 7
            visible: root.shown === 3
            source: visible ? ((typeof win !== "undefined" && win.night === true) ? "AuthorHallNight.svg" : "AuthorHall.svg") : ""
            fillMode: Image.Stretch
            opacity: win.night ? .48 : .31
        }
        SettingsHall {
            objectName: "settingsHall"
            anchors.fill: parent
            anchors.margins: 7
            visible: root.shown === 2
            activeSection: settingsPage.hoveredSection
            motionAllowed: prefs.motion
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 6
            radius: 10
            color: "transparent"
            border.color: Night.color((typeof win !== "undefined" && win.night === true), "#e2bd94", "edge")
        }
        Repeater {
            model: 4
            Item {
                width: 20
                height: 20
                x: index % 2 ? sheet.width - 27 : 7
                y: index < 2 ? 7 : sheet.height - 27
                rotation: index % 2 === 0 ? (index === 0 ? 0 : 270) : (index === 1 ? 90 : 180)
                Rectangle {
                    x: 4
                    y: 4
                    width: 7
                    height: 7
                    rotation: 45
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#b75b62", "surface")
                }
                Rectangle {
                    x: 16
                    y: 6
                    width: 36
                    height: 1
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#c89a68", "surface")
                }
                Rectangle {
                    x: 6
                    y: 16
                    width: 1
                    height: 36
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#c89a68", "surface")
                }
            }
        }
        Item {
            id: body
            property real progress: 1
            property int gap: sheet.width < 760 ? 22 : 30
            width: sheet.width - gap * 2
            height: sheet.height - 2 * gap
            x: gap + (1 - progress) * 17
            y: gap
            opacity: progress
            ColumnLayout {
                anchors.fill: parent
                spacing: 14
                visible: root.shown === 1
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    Note {
                        text: qsTr("Библиотека")
                        font.family: serif
                        font.bold: true
                        font.pixelSize: sheet.width < 720 ? 26 : 31
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#581e33", "ink")
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#e0b994", "surface")
                    }
                    Rectangle {
                        width: 7
                        height: 7
                        rotation: 45
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#bc7757", "surface")
                    }
                    Tag {
                        objectName: "createTop"
                        hot: true
                        text: qsTr("＋  Новый проект")
                        width: 158
                        height: 39
                        onClicked: win.beginImport()
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [qsTr("Черновики"), qsTr("Завершённые")]
                        AbstractButton {
                            id: status
                            property bool current: (index === 1) === root.done
                            objectName: index ? "finished" : "drafts"
                            text: modelData + "   " + studio.catalog.filter(p => p.done === (index === 1)).length
                            implicitWidth: caption.implicitWidth + 24
                            implicitHeight: 34
                            hoverEnabled: true
                            background: Rectangle {
                                radius: 5
                                color: status.current ? Night.color((typeof win !== "undefined" && win.night === true), "#392332", "surface") : status.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#ffe4e4", "surface") : "transparent"
                                border.color: status.visualFocus ? berry : "transparent"
                                Behavior on color {
                                    enabled: prefs.motion && !win.themeChanging
                                    ColorAnimation {
                                        duration: 150
                                    }
                                }
                            }
                            contentItem: Note {
                                id: caption
                                text: status.text
                                font.bold: true
                                font.pixelSize: 13
                                horizontalAlignment: Text.AlignHCenter
                                color: status.current ? Night.color((typeof win !== "undefined" && win.night === true), "#fff6e9", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#764359", "ink")
                            }
                            onClicked: root.setStatus(index === 1)
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Image {
                        visible: sheet.width > 650
                        width: 17
                        height: 17
                        source: ((typeof win !== "undefined" && win.night === true) ? "sortNight.svg" : "sort.svg")
                    }
                    Note {
                        visible: sheet.width > 650
                        text: qsTr("Сначала недавние")
                        font.pixelSize: 12
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#845864", "ink")
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7
                    ListView {
                        id: foldersList
                        Layout.fillWidth: true
                        Layout.preferredHeight: 39
                        clip: true
                        orientation: ListView.Horizontal
                        spacing: 7
                        model: [qsTr("Все папки"), qsTr("Без папки")].concat(studio.folders)
                        ScrollBar.horizontal: ScrollBar {}
                        delegate: Rectangle {
                            id: chip
                            property string folderId: index === 0 ? "*" : index === 1 ? "" : modelData
                            property bool current: root.filter === folderId
                            width: Math.min(170, folderText.implicitWidth + (index > 1 ? 46 : 24))
                            height: 33
                            radius: 6
                            border.color: current ? Night.color((typeof win !== "undefined" && win.night === true), "#c84361", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#e5cabc", "edge")
                            color: current ? Night.color((typeof win !== "undefined" && win.night === true), "#ffe5e3", "surface") : selectFolder.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#ffede5", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#fffdf8", "surface")
                            Behavior on color {
                                enabled: prefs.motion && !win.themeChanging
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                            AbstractButton {
                                id: selectFolder
                                hoverEnabled: true
                                objectName: "folder" + index
                                width: parent.width - (index > 1 ? 28 : 0)
                                height: parent.height
                                text: modelData
                                contentItem: Note {
                                    id: folderText
                                    text: modelData
                                    color: chip.current ? Night.color((typeof win !== "undefined" && win.night === true), "#9c173e", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#693e49", "ink")
                                    font.pixelSize: 13
                                    font.bold: chip.current
                                    leftPadding: 11
                                    rightPadding: 5
                                }
                                background: Rectangle {
                                    color: "transparent"
                                    border.color: selectFolder.visualFocus ? berry : "transparent"
                                    radius: 5
                                }
                                onClicked: root.setFolder(chip.folderId)
                            }
                            AbstractButton {
                                id: editFolderButton
                                visible: index > 1
                                objectName: "editFolder" + index
                                width: 28
                                height: 33
                                anchors.right: parent.right
                                text: "•••"
                                hoverEnabled: true
                                contentItem: Note {
                                    text: "•••"
                                    font.pixelSize: 12
                                    color: editFolderButton.hovered ? berry : wine
                                }
                                onClicked: root.editFolder(modelData)
                            }
                        }
                    }
                    Tag {
                        objectName: "addFolder"
                        text: qsTr("＋ Папка")
                        height: 33
                        onClicked: root.editFolder("")
                    }
                }
                Item {
                    id: content
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    NumberAnimation {
                        id: reveal
                        target: cards
                        property: "opacity"
                        from: .3
                        to: 1
                        duration: 160
                        easing.type: Easing.OutQuad
                    }
                    GridView {
                        id: cards
                        width: parent.width + gap
                        height: parent.height + gap
                        clip: true
                        model: root.projects
                        visible: count > 0
                        boundsBehavior: Flickable.StopAtBounds
                        objectName: "projectGrid"
                        onMovementStarted: if (root.currentDrawer && root.currentDrawer.item) root.currentDrawer.item.closePicker()
                        readonly property int columns: Math.max(2, Math.min(4, Math.floor(width / (prefs.dense ? 192 : 235))))
                        property int gap: parent.width < 735 ? 12 : 16
                        cellWidth: Math.floor(width / columns)
                        cellHeight: Math.floor(Math.min(height / 2, cellWidth * .97 + 21))
                        ScrollBar.vertical: ScrollBar {}
                        delegate: Item {
                            id: tile
                            property alias transitionCard: paper
                            width: cards.cellWidth - cards.gap
                            height: cards.cellHeight - cards.gap
                            property bool over: tap.hovered || more.hovered || footerHover.hovered || tap.visualFocus
                            property real lift: over ? 1 : 0
                            Behavior on lift {
                                enabled: prefs.motion
                                NumberAnimation {
                                    duration: 165
                                    easing.type: Easing.OutCubic
                                }
                            }
                            Rectangle {
                                id: paper
                                anchors.fill: parent
                                anchors.topMargin: 3 - tile.lift * 2
                                anchors.bottomMargin: tile.lift * 2
                                color: Night.color((typeof win !== "undefined" && win.night === true), "#fffdf9", "surface")
                                radius: 7
                                border.color: tile.over ? Night.color((typeof win !== "undefined" && win.night === true), "#bc3157", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#dbbcac", "edge")
                                Item {
                                    x: 7
                                    y: 7
                                    width: parent.width - 14
                                    height: parent.height - 75
                                    clip: true
                                    Rectangle {
                                        anchors.fill: parent
                                        color: Night.color((typeof win !== "undefined" && win.night === true), "#f6ded8", "surface")
                                    }
                                    Image {
                                        id: cover
                                        objectName: "cover" + index
                                        asynchronous: true
                                        cache: false
                                        anchors.fill: parent
                                        sourceSize.width: 460
                                        fillMode: Image.PreserveAspectCrop
                                        source: modelData.cover ? String(modelData.cover).replace(/\.256\.png$/, ".1280.png") : ""
                                        scale: 1 + tile.lift * .035
                                    }
                                    Image {
                                        visible: cover.status === Image.Error
                                        anchors.fill: parent
                                        source: visible ? modelData.cover : ""
                                        asynchronous: true
                                        cache: false
                                        fillMode: Image.PreserveAspectCrop
                                    }
                                    Rectangle {
                                        y: 9
                                        x: 8
                                        radius: 4
                                        height: 23
                                        width: Math.min(parent.width - 17, folderLabel.implicitWidth + 18)
                                        visible: !!modelData.folder
                                        color: Night.color((typeof win !== "undefined" && win.night === true), "#ed362130", "surface")
                                        Note {
                                            id: folderLabel
                                            anchors.fill: parent
                                            anchors.leftMargin: 9
                                            anchors.rightMargin: 6
                                            text: modelData.folder || ""
                                            font.pixelSize: 11
                                            color: Night.color((typeof win !== "undefined" && win.night === true), "#fff4df", "ink")
                                            font.bold: true
                                        }
                                    }
                                }
                                Item {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: 68
                                    z: 2
                                    clip: true
                                    Item {
                                        objectName: "metadata" + index
                                        width: parent.width
                                        height: parent.height
                                        // Slide down so the date never crosses the fixed ellipsis.
                                        y: drawer.slide * height
                                        visible: drawer.slide < 1
                                        AbstractButton {
                                            id: more
                                            enabled: !drawer.active
                                            objectName: "options" + index
                                            anchors.right: parent.right
                                            anchors.rightMargin: 5
                                            y: parent.height - 64
                                            width: 34
                                            height: 30
                                            hoverEnabled: true
                                            text: qsTr("Действия с проектом")
                                            background: Rectangle {
                                                radius: 5
                                                color: more.hovered || more.visualFocus ? Night.color((typeof win !== "undefined" && win.night === true), "#f8d5d7", "surface") : "transparent"
                                            }
                                            contentItem: Note {
                                                text: "•••"
                                                color: wine
                                                horizontalAlignment: Text.AlignHCenter
                                            }
                                            onClicked: root.openActions(drawer, visualFocus)
                                            Keys.onReturnPressed: root.openActions(drawer, true)
                                            Keys.onEnterPressed: root.openActions(drawer, true)
                                        }
                                        Note {
                                            x: 12
                                            y: parent.height - 62
                                            width: parent.width - 50
                                            height: 29
                                            font.pixelSize: 16
                                            font.bold: true
                                            text: modelData.name
                                            color: Night.color((typeof win !== "undefined" && win.night === true), "#382230", "ink")
                                        }
                                        Row {
                                            x: 12
                                            y: parent.height - 32
                                            height: 23
                                            spacing: 6
                                            Image {
                                                width: 15
                                                height: 15
                                                y: 4
                                                source: ((typeof win !== "undefined" && win.night === true) ? "stackNight.svg" : "stack.svg")
                                            }
                                            Note {
                                                text: root.slidesText(modelData.count)
                                                height: 23
                                                font.pixelSize: 12
                                                color: Night.color((typeof win !== "undefined" && win.night === true), "#805466", "ink")
                                            }
                                        }
                                        Note {
                                            visible: parent.width > 198
                                            anchors.right: parent.right
                                            anchors.rightMargin: 12
                                            y: parent.height - 32
                                            height: 23
                                            color: Night.color((typeof win !== "undefined" && win.night === true), "#956676", "ink")
                                            font.pixelSize: 12
                                            text: Qt.formatDate(new Date(Number(modelData.modified)), win.uiLanguage === "en" ? "yyyy-MM-dd" : "dd.MM.yyyy")
                                        }
                                    }
                                }
                                AbstractButton {
                                    id: tap
                                    width: parent.width
                                    height: parent.height - (drawer.active ? 68 : 0)
                                    objectName: "project" + index
                                    hoverEnabled: true
                                    text: modelData.name
                                    onClicked: win.openProjectCard(modelData, paper, root.done, root.filter)
                                    HoverHandler {
                                        cursorShape: Qt.PointingHandCursor
                                    }
                                    ToolTip.visible: hovered && String(modelData.name).length > 20
                                    ToolTip.delay: 600
                                    ToolTip.text: modelData.name
                                }
                                Item {
                                    anchors.bottom: parent.bottom
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: parent.width - 2
                                    height: 68
                                    clip: true
                                    HoverHandler { id: footerHover; enabled: drawer.active; blocking: false }
                                    Loader {
                                        id: drawer
                                        objectName: "actionDrawer" + index
                                        width: parent.width
                                        height: parent.height
                                        y: (slide - 1) * height
                                        active: false
                                        property real slide: 0
                                        property bool opened: root.currentDrawer === drawer
                                        readonly property Item card: paper
                                        enabled: opened
                                        function moveTo(end, instant) {
                                            slideAnimation.stop()
                                            if (instant || !prefs.motion || slide === end) {
                                                slide = end
                                                if (!end) active = false
                                                return
                                            }
                                            slideAnimation.from = slide
                                            slideAnimation.to = end
                                            slideAnimation.duration = end ? 250 : 190
                                            slideAnimation.start()
                                        }
                                        function showActions(keyboard) {
                                            restoreAfterClose = false
                                            active = true
                                            moveTo(1, false)
                                            if (item) item.focusFirst(keyboard)
                                        }
                                        function dismiss(restore, instant) {
                                            if (item) item.closePicker()
                                            moveTo(0, instant)
                                            if (restore) {
                                                if (!active) more.forceActiveFocus(Qt.TabFocusReason)
                                                else restoreAfterClose = true
                                            }
                                        }
                                        property bool restoreAfterClose: false
                                        onActiveChanged: {
                                            if (!active && restoreAfterClose && root.currentDrawer === null)
                                                more.forceActiveFocus(Qt.TabFocusReason)
                                            restoreAfterClose = false
                                        }
                                        NumberAnimation {
                                            id: slideAnimation
                                            target: drawer
                                            property: "slide"
                                            easing.type: Easing.InOutCubic
                                            onFinished: if (!drawer.opened) drawer.active = false
                                        }
                                        sourceComponent: CardActions {
                                            placementOffsetY: -drawer.y
                                            project: modelData
                                            folderNames: studio.folders
                                            motion: prefs.motion
                                            onDismiss: root.dismissActions(true)
                                            onCommit: (field, value) => {
                                                const id = modelData.id
                                                root.dismissActions(false)
                                                studio.metadata(id, field, value)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Column {
                        anchors.centerIn: parent
                        width: parent.width
                        spacing: 14
                        visible: root.projects.length === 0
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            source: (win.night ? "emptyNight.svg" : "empty.svg")
                            width: 215
                            height: 136
                        }
                        Note {
                            anchors.horizontalCenter: parent.horizontalCenter
                            font.family: serif
                            font.bold: true
                            font.pixelSize: 23
                            color: wine
                            text: root.done ? qsTr("Завершённых проектов пока нет") : root.filter !== "*" ? qsTr("В этой папке пока пусто") : qsTr("Первая карусель")
                        }
                        Note {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            color: Night.color((typeof win !== "undefined" && win.night === true), "#825061", "ink")
                            text: root.done ? qsTr("Сменить статус можно в меню ••• на обложке.") : root.filter !== "*" ? qsTr("Проект можно переместить сюда через меню •••.") : qsTr("Добавьте свои изображения или ссылку на пост Telegram.")
                        }
                        Tag {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.filter !== "*" ? qsTr("Все папки") : root.done ? qsTr("К черновикам") : qsTr("Создать проект")
                            hot: true
                            onClicked: root.filter !== "*" ? root.setFolder("*") : root.done ? root.setStatus(false) : win.beginImport()
                        }
                    }
                }
            }
            SettingsShelf {
                id: settingsPage
                z: 1
                anchors.fill: parent
                anchors.margins: Math.min(20, parent.height * .025)
                anchors.topMargin: parent.height < 565 ? 5 : anchors.margins
                anchors.bottomMargin: parent.height < 565 ? 5 : anchors.margins
                visible: root.shown === 2
                preferences: prefs
                onBack: wheel.clickAt(1)
            }
            Column {
                objectName: root.shown === 3 ? "authorCredits" : ""
                visible: root.shown === 0 || root.shown === 3
                anchors.centerIn: parent
                width: Math.min(parent.width - 20, 480)
                spacing: 19
                Image {
                    sourceSize.width: 400
                    source: root.shown === 0 ? (win.night ? "emptyNight.svg" : "empty.svg") : root.shown === 3 ? (win.night ? "PorcelainMenuNight.svg" : "Porcelain.svg") : (win.night ? "crestNight.svg" : "crest.svg")
                    height: root.shown === 3 || root.shown === 0 ? 136 : 74
                    width: 260
                    fillMode: Image.PreserveAspectFit
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Note {
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.family: serif
                    font.pixelSize: 30
                    font.bold: true
                    color: wine
                    text: [qsTr("Новая карусель"), "", qsTr("Настройки"), "TeapotGrid"][root.shown]
                }
                Note {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#794259", "ink")
                    font.pixelSize: 16
                    text: [qsTr("Выберите PNG, JPEG или WebP либо вставьте ссылку на открытый пост Telegram."), "", qsTr("Оформление главного меню"), qsTr("Идея и художественное направление — Goro\nРазработка — Dottie")][root.shown]
                }
                Note {
                    visible: root.shown === 3
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.letterSpacing: 2
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#913047", "ink")
                    text: qsTr("ВЕРСИЯ   0.11.0")
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 12
                    Tag {
                        objectName: root.shown === 2 ? "" : "backLibrary"
                        text: qsTr("К библиотеке")
                        onClicked: wheel.clickAt(1)
                    }
                    Tag {
                        visible: root.shown === 0
                        hot: true
                        text: qsTr("Выбрать материалы")
                        onClicked: win.beginImport()
                    }
                }
            }
        }
    }
}





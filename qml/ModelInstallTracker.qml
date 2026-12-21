import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

AbstractButton {
    id: tracker
    property var service: typeof rewriteService !== "undefined" ? rewriteService : null
    property bool motion: true
    property bool compact: false
    property bool iconOnly: false
    property bool progressOnly: false
    readonly property string phase: service ? service.installPhase : "idle"
    property bool fontDownloading: false
    property string fontPhase: ""
    property bool rewritingText: false
    readonly property bool downloading: phase === "downloading"
    readonly property bool verifying: phase === "verifying"
    readonly property bool active: downloading || verifying
    readonly property real progress: downloading && service ? service.localProgress : -1
    readonly property bool hasModelTask: phase !== "idle"
    readonly property int runningCount: (active ? 1 : 0) + (fontDownloading ? 1 : 0) + (rewritingText ? 1 : 0)
    readonly property bool hasTask: hasModelTask || runningCount > 0
    readonly property string indicatorTitle: runningCount > 1 ? qsTr("Задачи: %1").arg(runningCount)
        : fontDownloading ? qsTr("Скачивание шрифта") : rewritingText ? qsTr("Рерайт текста") : compact ? shortTitle : titleForPhase
    readonly property string titleForPhase: ({
        downloading: qsTr("Загрузка модели"),
        verifying: qsTr("Проверка модели"),
        ready: qsTr("Модель готова"),
        error: qsTr("Сбой установки"),
        cancelled: qsTr("Установка отменена")
    })[phase] || qsTr("Установка модели")
    readonly property string shortTitle: ({
        downloading: qsTr("Загрузка"),
        verifying: qsTr("Проверка"),
        cancelled: qsTr("Отменено")
    })[phase] || titleForPhase
    implicitWidth: compact ? 144 : 198
    implicitHeight: 36
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: indicatorTitle
    Accessible.description: progress >= 0 ? qsTr("Загружено %1% текущей части. Нажмите для подробностей.").arg(Math.round(100 * progress))
       : qsTr("Нажмите для подробностей.")
    ToolTip.visible: hovered && !details.visible
    ToolTip.delay: 450
    ToolTip.text: tracker.indicatorTitle + " · " + Accessible.description
    onClicked: {
        const overlay = Overlay.overlay
        if (!overlay) return
        const local = mapToItem(overlay, width - details.width, height + 6)
        details.x = Math.min(overlay.width - details.width - 8, Math.max(8, local.x))
        details.y = local.y + details.implicitHeight < overlay.height - 8
                    ? Math.max(8, local.y)
                    : Math.max(8, mapToItem(overlay, 0, 0).y - details.implicitHeight - 6)
        details.open()
    }
    onHasTaskChanged: if (!hasTask) details.close()

    background: Rectangle {
        radius: 6
        color: tracker.hovered || tracker.down ? win.skin("#f0ced8", "surface") : win.skin("#fff1eb", "surface")
        border.width: tracker.visualFocus ? 2 : 1
        border.color: win.skin(tracker.visualFocus || tracker.hovered ? "#ad5671" : "#dfb4b1", "edge")
    }
    contentItem: Item {
        Rectangle {
            id: badge
            x: tracker.iconOnly ? (parent.width - width) / 2 : tracker.compact ? 6 : 8
            y: tracker.runningCount ? (tracker.iconOnly ? 10 : 8) : (parent.height - height) / 2
            width: 7; height: 7; radius: 2; rotation: 45
            color: win.skin(tracker.phase === "ready" ? "#367c64" : "#a85072", "accent")
        }
        Note {
            visible: !tracker.iconOnly && !tracker.progressOnly
            anchors.left: badge.right; anchors.leftMargin: 5
            anchors.right: figure.left; anchors.rightMargin: 4
            height: tracker.runningCount ? 23 : parent.height
            font.pixelSize: tracker.compact ? 11 : 12
            font.bold: true
            color: win.skin("#59253e", "ink")
            text: tracker.indicatorTitle
        }
        Note {
            id: figure
            visible: !tracker.iconOnly
            anchors.right: parent.right; anchors.rightMargin: 7
            height: tracker.runningCount ? 23 : parent.height
            font.pixelSize: tracker.compact ? 10 : 11
            color: win.skin("#8a3450", "ink")
            text: tracker.progress >= 0 ? Math.round(100 * tracker.progress) + "%" : "›"
        }
        Rectangle {
            visible: tracker.runningCount > 0
            anchors.left: parent.left; anchors.right: parent.right
            anchors.bottom: parent.bottom; anchors.margins: tracker.iconOnly ? 4 : 7
            height: 4; radius: 2; clip: true
            color: win.skin("#eed5d9", "surface")
            Rectangle {
                height: parent.height; radius: 2
                width: parent.width * (tracker.progress >= 0 ? Math.max(0, Math.min(1, tracker.progress)) : .27)
                x: tracker.motion && tracker.progress < 0 ? (parent.width + width) * tracker.sweep - width : 0
                color: win.skin("#b55a79", "accent")
            }
        }
    }
    property real sweep: 0
    NumberAnimation on sweep {
        running: tracker.visible && tracker.runningCount > 0 && tracker.progress < 0 && tracker.motion
        from: 0; to: 1; duration: 1300
        loops: Animation.Infinite
    }

    Popup {
        id: details
        objectName: tracker.objectName + "Details"
        parent: Overlay.overlay
        width: Math.min(306, parent ? parent.width - 16 : 306)
        padding: 11
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle {
            radius: 7
            color: win.skin("#fff8f1", "surface")
            border.color: win.skin("#ce8799", "edge")
        }
        contentItem: ColumnLayout {
            spacing: 8
            Note {
                Layout.fillWidth: true
                text: qsTr("Фоновые задачи")
                font.pixelSize: 15; font.bold: true
                color: win.skin("#702640", "ink")
            }
            Rectangle {
                visible: tracker.hasModelTask
                Layout.fillWidth: true
                implicitHeight: modelInfo.implicitHeight + 14
                radius: 5; color: win.skin("#fff1eb", "surface")
                ColumnLayout {
                    id: modelInfo
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 7; spacing: 6
                    Note {
                        Layout.fillWidth: true; font.bold: true
                        color: win.skin("#702640", "ink")
                        text: tracker.titleForPhase + (tracker.service && tracker.service.installModel
                            ? " · " + tracker.service.installModel : "")
                    }
                    Note {
                        Layout.fillWidth: true; wrapMode: Text.Wrap
                        color: win.skin("#674153", "ink")
                        text: tracker.phase === "error" ? tracker.service.installError
                            : tracker.phase === "ready" ? qsTr("Модель можно использовать в рерайте.")
                            : tracker.phase === "cancelled" ? qsTr("Можно снова запустить установку в настройках ИИ.")
                            : tracker.verifying ? qsTr("Проверяем, что модель появилась в Ollama.")
                            : tracker.service ? tracker.service.localMessage : ""
                    }
                    AiInstallProgress {
                        Layout.fillWidth: true
                        visible: tracker.active
                        motion: tracker.motion
                        progress: tracker.progress
                        received: tracker.service ? tracker.service.localBytesReceived : 0
                        total: tracker.service ? tracker.service.localBytesTotal : 0
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Item { Layout.fillWidth: true }
                        StudioButton {
                            objectName: tracker.objectName + "Cancel"
                            visible: tracker.downloading
                            text: qsTr("Отменить")
                            onClicked: tracker.service.cancelLocalInstall()
                        }
                        StudioButton {
                            objectName: tracker.objectName + "Dismiss"
                            visible: !tracker.active
                            text: qsTr("Скрыть уведомление")
                            onClicked: tracker.service.dismissLocalInstall()
                        }
                    }
                }
            }
            Rectangle {
                objectName: tracker.objectName + "Font"
                visible: tracker.fontDownloading
                Layout.fillWidth: true
                implicitHeight: fontInfo.implicitHeight + 14
                radius: 5; color: win.skin("#fff1eb", "surface")
                ColumnLayout {
                    id: fontInfo
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 7; spacing: 6
                    Note { Layout.fillWidth: true; text: qsTr("Скачивание шрифта"); font.bold: true }
                    Note {
                        Layout.fillWidth: true; wrapMode: Text.Wrap
                        text: tracker.fontPhase || qsTr("Ждём файл шрифта…")
                    }
                    AiInstallProgress {
                        Layout.fillWidth: true
                        progress: -1
                        motion: tracker.motion
                        showCaption: false
                        Accessible.name: qsTr("Скачивание шрифта")
                    }
                }
            }
            Rectangle {
                objectName: tracker.objectName + "Rewrite"
                visible: tracker.rewritingText
                Layout.fillWidth: true
                implicitHeight: rewriteInfo.implicitHeight + 14
                radius: 5; color: win.skin("#fff1eb", "surface")
                ColumnLayout {
                    id: rewriteInfo
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 7; spacing: 6
                    Note { Layout.fillWidth: true; text: qsTr("Рерайт текста"); font.bold: true }
                    Note { Layout.fillWidth: true; text: qsTr("Ждём ответ модели…") }
                    AiInstallProgress {
                        Layout.fillWidth: true
                        progress: -1
                        motion: tracker.motion
                        showCaption: false
                        Accessible.name: qsTr("Рерайт текста")
                    }
                }
            }
        }
    }
}

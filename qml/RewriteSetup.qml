import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Dialog {
    id: setup
    objectName: "rewriteSetup"
    property var service
    property bool choosing: true
    readonly property bool cloud: service && service.mode === 0
    readonly property bool ready: service && (cloud
        ? service.hasCloudKey && service.unbilledConfirmed : service.localReady)
    signal continueRequested()
    modal: true
    closePolicy: Popup.CloseOnEscape
    anchors.centerIn: parent
    width: Math.min(580, parent.width - 32)
    height: Math.min(choosing ? 304 : Math.max(324, setupForm.implicitHeight + 130), parent.height - 44)
    padding: 16

    function start() {
        choosing = true
        open()
    }
    function choose(mode) {
        if (!service || (mode !== 1 && service.localState === "pulling")) return
        service.mode = mode
        choosing = false
        if (mode === 1 && service.localState !== "checking" && service.localState !== "pulling")
            service.checkLocal()
    }

    background: Rectangle {
        radius: 11; border.width: 2
        color: win.skin("#fff3eb", "surface"); border.color: win.skin("#b76c84", "edge")
    }
    header: Rectangle {
        height: 45; radius: 9
        color: win.skin("#533044", "material")
        Note {
            anchors.fill: parent; anchors.leftMargin: 15; anchors.rightMargin: 15
            text: setup.choosing ? qsTr("Как настроим ИИ?") : setup.cloud ? qsTr("Настройка Gemini") : qsTr("Настройка локальной модели")
            font.pixelSize: 20; font.bold: true; color: "#fffaf6"
        }
    }
    contentItem: ColumnLayout {
        spacing: 12
        ColumnLayout {
            visible: setup.choosing
            Layout.fillHeight: true; Layout.fillWidth: true
            spacing: 9
            Note {
                Layout.fillWidth: true
                text: qsTr("Выберите, где будет обрабатываться текст. Режим можно изменить позже.")
                wrapMode: Text.Wrap
                color: win.skin("#674153", "ink")
            }
            StudioButton {
                objectName: "rewriteSetupCloud"
                enabled: !setup.service || setup.service.localState !== "pulling"
                Layout.fillWidth: true; Layout.preferredHeight: 38
                text: qsTr("Облако · Gemini")
                onClicked: setup.choose(0)
            }
            Note {
                Layout.fillWidth: true
                text: qsTr("Не нужно скачивать модель. Потребуется ключ Google AI Studio; запрос будет отправляться в Google.")
                wrapMode: Text.Wrap
                color: win.skin("#674153", "ink")
            }
            StudioButton {
                objectName: "rewriteSetupLocal"
                Layout.fillWidth: true; Layout.preferredHeight: 38
                text: qsTr("На устройстве · Ollama")
                onClicked: setup.choose(1)
            }
            Note {
                Layout.fillWidth: true
                text: qsTr("Нужно один раз установить Ollama и скачать модель. После этого текст остаётся на компьютере.")
                wrapMode: Text.Wrap
                color: win.skin("#674153", "ink")
            }
            Item { Layout.fillHeight: true }
        }
        ScrollView {
            Layout.fillWidth: true; Layout.fillHeight: true
            visible: !setup.choosing
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            contentWidth: availableWidth
            RewriteSettings {
                id: setupForm
                objectName: "rewriteOnboardingSettings"
                width: parent ? parent.width : 1
                service: setup.service
                hideModeChoice: true
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 7
            StudioButton {
                text: setup.choosing ? qsTr("Закрыть") : qsTr("Назад")
                onClicked: setup.choosing ? setup.close() : setup.choosing = true
            }
            Item { Layout.fillWidth: true }
            StudioButton {
                objectName: "rewriteSetupContinue"
                visible: !setup.choosing
                enabled: setup.ready
                kind: StudioButton.Primary
                text: qsTr("К редактору")
                onClicked: { setup.close(); setup.continueRequested() }
            }
        }
    }
}

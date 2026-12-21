import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Dialog {
    id: help
    objectName: "geminiHelp"
    modal: true
    anchors.centerIn: parent
    width: Math.min(510, parent.width - 30)
    padding: 16
    closePolicy: Popup.CloseOnEscape
    background: Rectangle {
        radius: 10
        color: win.skin("#fff8ef", "surface")
        border.color: win.skin("#bd758b", "edge")
    }
    contentItem: ColumnLayout {
        spacing: 11
        Note {
            Layout.fillWidth: true
            text: qsTr("Как получить ключ Gemini")
            font.pixelSize: 21; font.bold: true
            color: win.skin("#702640", "ink")
        }
        Repeater {
            model: [
                qsTr("Откройте Google AI Studio и войдите в свой аккаунт Google."),
                qsTr("В разделе API Keys нажмите Create API key. Выберите проект с бесплатным тарифом. Не подключайте к нему платёжный аккаунт."),
                qsTr("Скопируйте ключ целиком. Вернитесь в TeapotGrid, вставьте его в поле API-ключа и нажмите «Использовать в сессии»."),
                qsTr("Подтвердите, что проект без биллинга. Не делитесь ключом: он даёт доступ к вашим лимитам.")
            ]
            RowLayout {
                required property int index
                required property string modelData
                Layout.fillWidth: true
                spacing: 9
                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    implicitWidth: 22; implicitHeight: 22
                    radius: 5; color: win.skin("#f0ced8", "surface")
                    Note { anchors.centerIn: parent; text: index + 1; font.bold: true; color: win.skin("#8a3450", "ink") }
                }
                Note {
                    Layout.fillWidth: true
                    text: modelData; wrapMode: Text.Wrap
                    color: win.skin("#674153", "ink")
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            StudioButton { text: qsTr("Закрыть"); onClicked: help.close() }
            Item { Layout.fillWidth: true }
            StudioButton {
                kind: StudioButton.Primary
                text: qsTr("Открыть Google AI Studio ↗")
                onClicked: Qt.openUrlExternally("https://aistudio.google.com/apikey")
            }
        }
    }
}

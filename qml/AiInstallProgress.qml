import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: meter
    property real progress: -1
    property bool motion: true
    property bool showCaption: true
    property real received: 0
    property real total: 0
    function formatBytes(n) { return (n / 1048576).toLocaleString(Qt.locale(win.uiLanguage), "f", n < 10485760 ? 1 : 0) }
    property real sweep: 0
    spacing: 4
    Accessible.role: Accessible.ProgressBar
    Accessible.name: qsTr("Установка модели")
    Accessible.description: progressLabel.text

    NumberAnimation on sweep {
        running: meter.visible && meter.progress < 0 && meter.motion
        from: 0; to: 1; duration: 1300
        loops: Animation.Infinite
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 8
        clip: true
        radius: 4
        color: win.skin("#eed5d9", "surface")
        Rectangle {
            height: parent.height
            x: meter.progress < 0 && meter.motion ? (parent.width + width) * meter.sweep - width : 0
            width: parent.width * (meter.progress < 0 ? .26 : Math.max(0, Math.min(1, meter.progress)))
            radius: 4
            color: win.skin("#b55a79", "accent")
            Behavior on width { enabled: meter.motion && meter.progress >= 0; NumberAnimation { duration: 140 } }
        }
    }
    Note {
        id: progressLabel
        visible: meter.showCaption
        Layout.fillWidth: true
        text: meter.progress < 0 ? qsTr("Подготовка или проверка файлов…") : qsTr("%1% текущей части · %2 / %3 МиБ").arg(Math.round(100 * meter.progress))
              .arg(meter.formatBytes(meter.received)).arg(meter.formatBytes(meter.total))
        color: win.skin("#674153", "ink")
        font.pixelSize: 12
    }
}

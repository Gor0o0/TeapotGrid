import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ScrollView {
    id: shelf
    objectName: "settingsShelf"
    property var preferences
    signal back()
    readonly property bool shortShelf: height < 550
    readonly property int hoveredSection: appearanceCard.inside ? 0 : libraryCard.inside ? 1
                                          : memoryCard.inside ? 2 : -1
    clip: true
    contentWidth: availableWidth
    contentHeight: sheet.y + sheet.implicitHeight + 10
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    onVisibleChanged: if (visible) studioFonts.measure()

    function bytes(number) {
        if (number === undefined || number === null) return "…"
        if (number < 1024) return number + " Б"
        if (number < 1048576) return (number / 1024).toLocaleString(Qt.locale("ru_RU"), "f", 1) + " КБ"
        if (number < 1073741824) return (number / 1048576).toLocaleString(Qt.locale("ru_RU"), "f", 1) + " МБ"
        return (number / 1073741824).toLocaleString(Qt.locale("ru_RU"), "f", 2) + " ГБ"
    }

    component GroupCard: Rectangle {
        id: card
        default property alias entries: groupBody.data
        property string title
        property string index
        readonly property bool inside: groupHover.hovered
        HoverHandler { id: groupHover }
        implicitHeight: groupBody.implicitHeight + (shelf.shortShelf ? 18 : 26)
        color: "#fbfff7ed"
        radius: 8
        border.color: "#e7b6ac"
        property Item accent: Rectangle {
            parent: card
            x: 13; y: 0; width: 43; height: 2; color: "#aa4865"; radius: 1
        }
        property Item body: ColumnLayout {
            id: groupBody
            parent: card
            x: 14
            y: shelf.shortShelf ? 9 : 13
            width: parent.width - 28
            spacing: shelf.shortShelf ? 5 : 7
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Note { text: card.index; color: "#9b4865"; font.bold: true; font.pixelSize: 11 }
                Note { text: card.title; color: wine; font.bold: true; font.pixelSize: 16 }
            }
        }
    }
    component StorageLine: RowLayout {
        property string name
        property var amount
        Layout.fillWidth: true
        Note { text: parent.name; color: "#794259"; Layout.fillWidth: true }
        Note { text: shelf.bytes(parent.amount); color: wine; font.bold: true }
    }
    ColumnLayout {
        id: sheet
        objectName: "settingsCards"
        width: Math.max(130, Math.min(490, shelf.availableWidth * (shelf.availableWidth < 690 ? .62 : shelf.shortShelf ? .51 : .53)))
        x: Math.max(15, shelf.availableWidth * (shelf.availableWidth < 690 ? .09 : .132))
        y: shelf.shortShelf ? 6 : 10
        spacing: shelf.shortShelf ? 8 : 12
        Column {
            Layout.fillWidth: true
            spacing: 1
            Note {
                text: "ГАЛЕРЕЯ  /  ЗАЗЕРКАЛЬЕ"
                color: "#805168"; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.65
            }
            Note {
                text: "Настройки"
                color: "#62223f"; font.family: serif; font.pixelSize: shelf.shortShelf ? 30 : 33; font.bold: true
            }
        }
        GroupCard {
            id: appearanceCard
            objectName: "appearanceCard"
            title: "Оформление"
            index: "01"
            Layout.fillWidth: true
            StudioCheck {
                objectName: "motionSetting"
                Layout.fillWidth: true
                switchAppearance: true
                font.bold: true
                motion: shelf.preferences.motion
                checked: shelf.preferences.motion
                text: "Плавные переходы и вращение"
                onClicked: shelf.preferences.motion = checked
            }
        }
        GroupCard {
            id: libraryCard
            objectName: "libraryCard"
            title: "Библиотека"
            index: "02"
            Layout.fillWidth: true
            StudioCheck {
                objectName: "denseSetting"
                Layout.fillWidth: true
                switchAppearance: true
                font.bold: true
                motion: shelf.preferences.motion
                checked: shelf.preferences.dense
                text: "Компактные обложки проектов"
                onClicked: shelf.preferences.dense = checked
            }
        }
        GroupCard {
            id: memoryCard
            objectName: "memoryCard"
            title: "Управление памятью"
            index: "03"
            Layout.fillWidth: true
            RowLayout {
                Layout.fillWidth: true
                Note { text: "Занято всего"; color: wine; font.bold: true; Layout.fillWidth: true }
                Note { text: shelf.bytes(studioFonts.sizes.total); color: "#a02651"; font.pixelSize: 19; font.bold: true }
            }
            Rectangle {
                Layout.fillWidth: true
                height: 7
                radius: 4
                color: "#ebced6"
                clip: true
                Row {
                    id: segments
                    anchors.fill: parent
                    property real total: Math.max(1, studioFonts.sizes.total || 0)
                    Rectangle { width: segments.width * (studioFonts.sizes.app || 0) / segments.total; height: segments.height; color: "#9b395a" }
                    Rectangle { width: segments.width * ((studioFonts.sizes.projects || 0) + (studioFonts.sizes.settings || 0)) / segments.total; height: segments.height; color: "#d198ab" }
                    Rectangle { width: segments.width * (studioFonts.sizes.cache || 0) / segments.total; height: segments.height; color: "#c4965e" }
                }
            }
            StorageLine { name: "Приложение"; amount: studioFonts.sizes.app }
            StorageLine {
                name: "Проекты и настройки"
                amount: studioFonts.sizes.projects === undefined ? undefined
                    : studioFonts.sizes.projects + studioFonts.sizes.settings
            }
            StorageLine { name: "Кэш загрузок"; amount: studioFonts.sizes.cache }
            StudioButton {
                objectName: "clearFontCache"
                text: "Очистить кэш"
                enabled: !studioFonts.measuring && (studioFonts.sizes.cache || 0) > 0
                onClicked: studioFonts.clearCache()
            }
            Note {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: "#794259"
                text: "Удаляются только временные загрузки. Установленные шрифты в проектах, изображения и настройки останутся."
            }
        }
        Tag {
            text: "К библиотеке"
            objectName: "backLibrary"
            onClicked: shelf.back()
        }
    }
}

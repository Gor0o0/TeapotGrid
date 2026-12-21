import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "NightPalette.js" as Night

ScrollView {
    id: shelf
    objectName: "settingsShelf"
    property var preferences
    signal back()
    readonly property bool shortShelf: height < 550
    readonly property int hoveredSection: appearanceCard.inside ? 0 : libraryCard.inside ? 1
                                          : memoryCard.inside ? 2 : -1
    clip: true
    readonly property real settingsInnerWidth: Math.max(0, width - 12)
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    onVisibleChanged: if (visible) studioFonts.measure()

    function bytes(number) {
        if (number === undefined || number === null) return "…"
        if (number < 1024) return number + qsTr(" Б")
        if (number < 1048576) return (number / 1024).toLocaleString(Qt.locale(win.uiLanguage), "f", 1) + qsTr(" КБ")
        if (number < 1073741824) return (number / 1048576).toLocaleString(Qt.locale(win.uiLanguage), "f", 1) + qsTr(" МБ")
        return (number / 1073741824).toLocaleString(Qt.locale(win.uiLanguage), "f", 2) + qsTr(" ГБ")
    }

    component GroupCard: Rectangle {
        id: card
        default property alias entries: groupBody.data
        property string title
        property string index
        readonly property bool inside: groupHover.hovered
        HoverHandler { id: groupHover }
        implicitHeight: groupBody.implicitHeight + (shelf.shortShelf ? 18 : 26)
        color: Night.color((typeof win !== "undefined" && win.night === true), "#fbfff7ed", "surface")
        radius: 8
        border.color: Night.color((typeof win !== "undefined" && win.night === true), "#e7b6ac", "edge")
        property Item accent: Rectangle {
            parent: card
            x: 13; y: 0; width: 43; height: 2; color: Night.color((typeof win !== "undefined" && win.night === true), "#aa4865", "surface"); radius: 1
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
                Note { text: card.index; color: Night.color((typeof win !== "undefined" && win.night === true), "#9b4865", "ink"); font.bold: true; font.pixelSize: 11 }
                Note { text: card.title; color: wine; font.bold: true; font.pixelSize: 16 }
            }
        }
    }
    component StorageLine: RowLayout {
        property string name
        property var amount
        Layout.fillWidth: true
        Note { text: parent.name; color: Night.color((typeof win !== "undefined" && win.night === true), "#794259", "ink"); Layout.fillWidth: true }
        Note { text: shelf.bytes(parent.amount); color: wine; font.bold: true }
    }
    Flickable {
        id: settingsContent
        objectName: "settingsContent"
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        contentWidth: width
        contentHeight: sheet.y + sheet.implicitHeight + 10
        ColumnLayout {
            id: sheet
            objectName: "settingsCards"
            width: Math.max(130, Math.min(490, shelf.settingsInnerWidth * (shelf.settingsInnerWidth < 690 ? .62 : shelf.shortShelf ? .51 : .53)))
            x: Math.max(15, shelf.settingsInnerWidth * (shelf.settingsInnerWidth < 690 ? .09 : .132))
            y: shelf.shortShelf ? 6 : 10
            spacing: shelf.shortShelf ? 8 : 12
            Column {
                Layout.fillWidth: true
                spacing: 1
                Note {
                    text: qsTr("ГАЛЕРЕЯ  /  ЗАЗЕРКАЛЬЕ")
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#805168", "ink"); font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.65
                }
                Note {
                    text: qsTr("Настройки")
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#62223f", "ink"); font.family: serif; font.pixelSize: shelf.shortShelf ? 30 : 33; font.bold: true
                }
            }
            GroupCard {
                id: appearanceCard
                objectName: "appearanceCard"
                title: qsTr("Оформление")
                index: "01"
                Layout.fillWidth: true
                StudioCheck {
                    objectName: "nightThemeSetting"
                    Layout.preferredHeight: shelf.shortShelf ? 33 : 37
                    Layout.fillWidth: true
                    switchAppearance: true
                    font.bold: true
                    motion: shelf.preferences.motion
                    checked: shelf.preferences.darkMode
                    text: qsTr("Ночная тема")
                    nextCheckState: function() { return checkState }
                    onClicked: win.setNightTheme(!win.night)
                }
                RowLayout {
                    objectName: "interfaceLanguageRow"
                    Layout.fillWidth: true
                    spacing: 10
                    Note {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        leftPadding: 11
                        text: qsTr("Язык интерфейса")
                        font.bold: true
                        color: wine
                    }
                    LanguagePicker {
                        objectName: "languagePicker"
                        Layout.preferredWidth: Math.min(212, (sheet.width - 28) * .51)
                        Layout.minimumWidth: 105
                        Layout.preferredHeight: shelf.shortShelf ? 32 : 35
                        model: win.uiLanguages
                        selectedLanguage: win.uiLanguage
                        Accessible.name: qsTr("Язык интерфейса")
                        enabled: studio.busy === ""
                        motion: shelf.preferences.motion
                        onLanguagePicked: code => win.chooseUiLanguage(code)
                    }
                }
                StudioCheck {
                    objectName: "motionSetting"
                    Layout.preferredHeight: shelf.shortShelf ? 33 : 37
                    Layout.fillWidth: true
                    switchAppearance: true
                    font.bold: true
                    motion: shelf.preferences.motion
                    checked: shelf.preferences.motion
                    text: qsTr("Плавные переходы и вращение")
                    onClicked: shelf.preferences.motion = checked
                }
                RowLayout {
                    objectName: "themeTransitionStyleRow"
                    Layout.fillWidth: true
                    spacing: 10
                    Note {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        leftPadding: 11
                        text: qsTr("Эффект смены темы")
                        wrapMode: Text.Wrap
                        font.bold: true
                        color: wine
                    }
                    StudioCombo {
                        objectName: "themeTransitionPicker"
                        optionNamePrefix: "themeTransition-"
                        popupName: "themeTransitionOptions"
                        Layout.preferredWidth: Math.min(212, (sheet.width - 28) * .51)
                        Layout.minimumWidth: 105
                        Layout.preferredHeight: shelf.shortShelf ? 32 : 35
                        Accessible.name: qsTr("Эффект смены темы")
                        textRole: "title"
                        valueRole: "code"
                        model: [{code:"gradient", title:qsTr("Градиент")}, {code:"stained", title:qsTr("Витраж")}]
                        currentIndex: shelf.preferences.themeTransitionStyle === "stained" ? 1 : 0
                        enabled: shelf.preferences.motion && !win.themeChanging
                        motion: shelf.preferences.motion
                        onActivated: index => shelf.preferences.themeTransitionStyle = valueAt(index)
                    }
                }
                RowLayout {
                    objectName: "projectTransitionRow"
                    Layout.fillWidth: true
                    spacing: 10
                    Note {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        leftPadding: 11
                        text: qsTr("Переход в редактор")
                        font.bold: true
                        color: wine
                    }
                    StudioCombo {
                        objectName: "projectTransitionPicker"
                        optionNamePrefix: "projectTransition-"
                        popupName: "projectTransitionOptions"
                        Layout.preferredWidth: Math.min(212, (sheet.width - 28) * .51)
                        Layout.minimumWidth: 105
                        Layout.preferredHeight: shelf.shortShelf ? 32 : 35
                        Accessible.name: qsTr("Переход в редактор")
                        textRole: "title"
                        valueRole: "code"
                        model: [{code:"door", title:qsTr("Дверь")}, {code:"wind", title:qsTr("Ветер")}]
                        currentIndex: shelf.preferences.projectTransition === "door" ? 0 : 1
                        motion: shelf.preferences.motion
                        onActivated: index => shelf.preferences.projectTransition = valueAt(index)
                    }
                }
                StudioCheck {
                    objectName: "skipStartupSetting"
                    Layout.preferredHeight: shelf.shortShelf ? 33 : 37
                    Layout.fillWidth: true
                    switchAppearance: true
                    font.bold: true
                    motion: shelf.preferences.motion
                    checked: shelf.preferences.skipStartup
                    text: qsTr("Отключить заставку")
                    onClicked: shelf.preferences.skipStartup = checked
                }
            }
            GroupCard {
                id: libraryCard
                objectName: "libraryCard"
                title: qsTr("Библиотека")
                index: "02"
                Layout.fillWidth: true
                StudioCheck {
                    objectName: "denseSetting"
                    Layout.preferredHeight: shelf.shortShelf ? 33 : 37
                    Layout.fillWidth: true
                    switchAppearance: true
                    font.bold: true
                    motion: shelf.preferences.motion
                    checked: shelf.preferences.dense
                    text: qsTr("Компактные обложки проектов")
                    onClicked: shelf.preferences.dense = checked
                }
            }
            GroupCard {
                id: rewriteCard
                objectName: "rewriteSettingsCard"
                title: qsTr("ИИ-редактор")
                index: "03"
                Layout.fillWidth: true
                RewriteSettings {
                    Layout.fillWidth: true
                    inlineInstallProgress: false
                    onOpenInstallStorage: {
                        const y = memoryCard.mapToItem(settingsContent.contentItem, 0, 0).y
                        settingsContent.contentY = Math.max(0, Math.min(y - 8,
                            settingsContent.contentHeight - settingsContent.height))
                    }
                }
            }
            GroupCard {
                id: memoryCard
                objectName: "memoryCard"
                title: qsTr("Управление памятью")
                index: "04"
                Layout.fillWidth: true
                ModelInstallTracker {
                    objectName: "settingsModelTracker"
                    Layout.fillWidth: true
                    visible: hasTask
                    motion: shelf.preferences.motion
                    fontDownloading: studioFonts.pending !== ""
                    fontPhase: studioFonts.status
                }
                RowLayout {
                    Layout.fillWidth: true
                    Note { text: qsTr("Занято всего"); color: wine; font.bold: true; Layout.fillWidth: true }
                    Note { text: shelf.bytes(studioFonts.sizes.total); color: Night.color((typeof win !== "undefined" && win.night === true), "#a02651", "ink"); font.pixelSize: 19; font.bold: true }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 7
                    radius: 4
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#ebced6", "surface")
                    clip: true
                    Row {
                        id: segments
                        anchors.fill: parent
                        property real total: Math.max(1, studioFonts.sizes.total || 0)
                        Rectangle { width: segments.width * (studioFonts.sizes.app || 0) / segments.total; height: segments.height; color: Night.color((typeof win !== "undefined" && win.night === true), "#9b395a", "surface") }
                        Rectangle { width: segments.width * ((studioFonts.sizes.projects || 0) + (studioFonts.sizes.settings || 0)) / segments.total; height: segments.height; color: Night.color((typeof win !== "undefined" && win.night === true), "#d198ab", "surface") }
                        Rectangle { width: segments.width * (studioFonts.sizes.cache || 0) / segments.total; height: segments.height; color: Night.color((typeof win !== "undefined" && win.night === true), "#c4965e", "surface") }
                    }
                }
                StorageLine { name: qsTr("Приложение"); amount: studioFonts.sizes.app }
                StorageLine {
                    name: qsTr("Проекты и настройки")
                    amount: studioFonts.sizes.projects === undefined ? undefined
                        : studioFonts.sizes.projects + studioFonts.sizes.settings
                }
                StorageLine { name: qsTr("Кэш загрузок"); amount: studioFonts.sizes.cache }
                StudioButton {
                    objectName: "clearFontCache"
                    text: qsTr("Очистить кэш")
                    enabled: !studioFonts.measuring && (studioFonts.sizes.cache || 0) > 0
                    onClicked: studioFonts.clearCache()
                }
                Note {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#794259", "ink")
                    text: qsTr("Удаляются только временные загрузки. Установленные шрифты в проектах, изображения и настройки останутся.")
                }
            }
            Tag {
                text: qsTr("К библиотеке")
                objectName: "backLibrary"
                onClicked: shelf.back()
            }
        }
    }
}

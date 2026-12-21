import QtQuick
import QtQuick.Controls

StudioCombo {
    id: picker
    property string selectedLanguage: "ru"
    signal languagePicked(string code)
    optionNamePrefix: "languageOption-"
    popupName: "languageMenu"
    textRole: "name"
    valueRole: "code"
    function syncSelection() {
        const match = indexOfValue(selectedLanguage)
        if (match >= 0 && currentIndex !== match)
            currentIndex = match
    }
    Component.onCompleted: Qt.callLater(syncSelection)
    onSelectedLanguageChanged: Qt.callLater(syncSelection)
    onModelChanged: Qt.callLater(syncSelection)
    onCountChanged: Qt.callLater(syncSelection)
    onActivated: function(index) {
        languagePicked(String(valueAt(index)))
        Qt.callLater(syncSelection)
    }

}

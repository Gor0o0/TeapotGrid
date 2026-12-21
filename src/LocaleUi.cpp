#include "LocaleUi.h"

#include <QCoreApplication>
#include <QDebug>
#include <QQmlEngine>
#include <QSettings>
#include <QVariantMap>
#include <algorithm>
#include <iterator>

namespace {
struct UiLanguage {
    const char *code;
    const char *name;
    const char *dictionary;
};

// Russian is the source language; other entries use their bundled QM file.
// Add an entry here when its dictionary is ready: the picker needs no edits.
constexpr UiLanguage options[] = {
    {"ru", u8"Русский", nullptr},
    {"en", "English", ":/qml/Locale_en.qm"},
};

QSettings localeSettings() {
    return QSettings(QSettings::IniFormat, QSettings::UserScope,
                     QStringLiteral("TeapotGrid"), QStringLiteral("Locale"));
}
}

LocaleUi::LocaleUi(QQmlEngine &engine) : engine_(engine) {
    apply(localeSettings().value(QStringLiteral("interfaceLanguage"), QStringLiteral("ru")).toString());
}

LocaleUi::~LocaleUi() {
    if (translator_) QCoreApplication::removeTranslator(translator_.get());
}

QVariantList LocaleUi::languages() {
    QVariantList list;
    for (const auto &option : options)
        list.append(QVariantMap{{QStringLiteral("code"), QString::fromLatin1(option.code)},
                                {QStringLiteral("name"), QString::fromUtf8(option.name)}});
    return list;
}

bool LocaleUi::apply(const QString &language) {
    const auto *selected = std::find_if(std::begin(options), std::end(options),
        [&language](const UiLanguage &option) { return language == QLatin1String(option.code); });
    if (selected == std::end(options)) return false;
    if (language == language_) return true;

    std::unique_ptr<QTranslator> next;
    if (selected->dictionary) {
        next = std::make_unique<QTranslator>();
        if (!next->load(QString::fromLatin1(selected->dictionary))) {
            qWarning() << "Embedded UI dictionary failed to load; keeping" << language_;
            return false;
        }
        if (!QCoreApplication::installTranslator(next.get())) return false;
    }
    if (translator_) QCoreApplication::removeTranslator(translator_.get());
    translator_ = std::move(next);
    language_ = language;
    engine_.setUiLanguage(language_);
    engine_.retranslate();
    emit languageChanged();
    return true;
}

void LocaleUi::setLanguage(const QString &language) {
    if (!apply(language)) return;
    auto settings = localeSettings();
    settings.setValue(QStringLiteral("interfaceLanguage"), language_);
    settings.sync();
}

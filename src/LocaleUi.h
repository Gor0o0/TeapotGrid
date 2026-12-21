#pragma once

#include <QObject>
#include <QString>
#include <QTranslator>
#include <QVariantList>
#include <memory>

class QQmlEngine;

class LocaleUi final : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString language READ language WRITE setLanguage NOTIFY languageChanged)
    Q_PROPERTY(QVariantList languages READ languages CONSTANT)
public:
    static QVariantList languages();
    explicit LocaleUi(QQmlEngine &engine);
    ~LocaleUi() override;
    QString language() const { return language_; }
    void setLanguage(const QString &language);

signals:
    void languageChanged();

private:
    bool apply(const QString &language);
    QQmlEngine &engine_;
    std::unique_ptr<QTranslator> translator_;
    QString language_ = QStringLiteral("ru");
};

#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

class QNetworkAccessManager;
class Studio;

class StudioFonts final : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList catalog READ catalog NOTIFY availabilityChanged)
    Q_PROPERTY(QVariantMap sizes READ sizes NOTIFY sizesChanged)
    Q_PROPERTY(bool measuring READ measuring NOTIFY sizesChanged)
    Q_PROPERTY(QString pending READ pending NOTIFY progressChanged)
    Q_PROPERTY(QString status READ status NOTIFY progressChanged)
public:
    explicit StudioFonts(Studio &studio);
    static QString family(const QString &fontId);
    QVariantList catalog() const;
    QVariantMap sizes() const { return m_sizes; }
    bool measuring() const { return m_measuring; }
    QString pending() const { return m_pending; }
    QString status() const { return m_status; }
    Q_INVOKABLE void choose(const QString &id);
    Q_INVOKABLE void detachChoice() { m_detached = true; }
    Q_INVOKABLE void measure();
    Q_INVOKABLE void clearCache();
signals:
    void availabilityChanged();
    void sizesChanged();
    void progressChanged();
    void applied();
private:
    Studio &m_studio;
    QNetworkAccessManager *m_network;
    QString m_cache, m_registeredProject, m_pending, m_status;
    QVariantMap m_sizes;
    bool m_detached = false;
    bool m_measuring = false, m_measureAgain = false;
    bool applyFont(const QString &id, const QByteArray &data, const QString &project);
    void registerProject();
};

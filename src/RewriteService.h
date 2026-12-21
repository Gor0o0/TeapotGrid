#pragma once

#include <QByteArray>
#include <QNetworkAccessManager>
#include <QObject>
#include <QPointer>
#include <QSettings>
#include <QString>

class QNetworkReply;

class RewriteService final : public QObject {
    Q_OBJECT
    Q_PROPERTY(int mode READ mode WRITE setMode NOTIFY modeChanged)
    Q_PROPERTY(int localSize READ localSize WRITE setLocalSize NOTIFY localSizeChanged)
    Q_PROPERTY(QString localModel READ localModel NOTIFY localSizeChanged)
    Q_PROPERTY(bool hasCloudKey READ hasCloudKey NOTIFY cloudConfigChanged)
    Q_PROPERTY(bool unbilledConfirmed READ unbilledConfirmed WRITE setUnbilledConfirmed NOTIFY cloudConfigChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString localState READ localState NOTIFY localChanged)
    Q_PROPERTY(QString localMessage READ localMessage NOTIFY localChanged)
    Q_PROPERTY(bool localReady READ localReady NOTIFY localChanged)
    Q_PROPERTY(bool localCanInstall READ localCanInstall NOTIFY localChanged)
    Q_PROPERTY(double localProgress READ localProgress NOTIFY localChanged)
    Q_PROPERTY(double localBytesReceived READ localBytesReceived NOTIFY localChanged)
    Q_PROPERTY(double localBytesTotal READ localBytesTotal NOTIFY localChanged)
    Q_PROPERTY(QString installPhase READ installPhase NOTIFY localChanged)
    Q_PROPERTY(QString installModel READ installModel NOTIFY localChanged)
    Q_PROPERTY(QString installError READ installError NOTIFY localChanged)

public:
    explicit RewriteService(QObject *parent = nullptr, int cloudTimeoutMs = 45000, int localTimeoutMs = 150000);
    ~RewriteService() override;

    int mode() const { return mode_; }
    int localSize() const { return localSize_; }
    QString localModel() const;
    QString localState() const { return localState_; }
    QString localMessage() const;
    bool localReady() const { return localState_ == QStringLiteral("ready"); }
    bool localCanInstall() const {
        return localServerSeen_ && localSetup_.isNull() &&
            (localState_ == QStringLiteral("missing") || localState_ == QStringLiteral("error"));
    }
    double localProgress() const;
    double localBytesReceived() const { return localBytesReceived_; }
    double localBytesTotal() const { return localBytesTotal_; }
    Q_INVOKABLE void checkLocal();
    Q_INVOKABLE void installLocalModel();
    Q_INVOKABLE void cancelLocalInstall();
    Q_INVOKABLE void dismissLocalInstall();
    QString installPhase() const { return installPhase_; }
    QString installModel() const { return installModel_; }
    QString installError() const { return installError_; }
    bool installActive() const {
        return installPhase_ == QStringLiteral("downloading") || installPhase_ == QStringLiteral("verifying");
    }
    bool hasCloudKey() const { return !key_.isEmpty(); }
    bool unbilledConfirmed() const { return unbilled_; }
    bool busy() const { return !reply_.isNull(); }
    void setMode(int value);
    void setLocalSize(int value);
    void setUnbilledConfirmed(bool value);
    Q_INVOKABLE bool setSessionKey(const QString &key);
    Q_INVOKABLE void forgetSessionKey();
    Q_INVOKABLE void start(const QString &source, const QString &instruction);
    Q_INVOKABLE void cancel();

signals:
    void modeChanged();
    void localSizeChanged();
    void localChanged();
    void cloudConfigChanged();
    void busyChanged();
    void completed(const QString &text);
    void failed(const QString &reason);

private:
    void setLocalState(const QString &state, const QString &detail = {});
    void requestLocalSetup(bool pull);
    void readLocalSetup(QNetworkReply *reply, bool pull, bool final = false);
    void stopLocalSetup();
    QPointer<QNetworkReply> localSetup_;
    QString localState_ = QStringLiteral("unknown");
    QString localDetail_;
    QString installPhase_ = QStringLiteral("idle");
    QString installModel_;
    QString installError_;
    QByteArray localSetupBuffer_;
    qsizetype localSetupBytes_ = 0;
    double localBytesReceived_ = 0;
    double localBytesTotal_ = 0;
    bool localServerSeen_ = false;
    bool localPullSuccess_ = false;
    bool localFinalizing_ = false;
    QSettings preferences_;
    QNetworkAccessManager cloud_;
    QNetworkAccessManager local_;
    QPointer<QNetworkReply> reply_;
    QByteArray key_;
    const int cloudTimeoutMs_;
    const int localTimeoutMs_;
    int mode_ = 0;
    int localSize_ = 0;
    bool unbilled_ = false;
};

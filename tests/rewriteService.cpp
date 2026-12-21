#include "../src/RewriteService.h"
#include <QCoreApplication>
#include <QElapsedTimer>
#include <QEventLoop>
#include <QHostAddress>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QTcpServer>
#include <QTcpSocket>
#include <QThread>
#include <QTimer>
#include <cstdio>

static bool until(const std::function<bool()> &condition, int ms = 1300) {
    QElapsedTimer elapsed;
    elapsed.start();
    while (!condition() && elapsed.elapsed() < ms) {
        QCoreApplication::processEvents(QEventLoop::AllEvents, 25);
        QThread::msleep(3);
    }
    return condition();
}
#define CHECK(x) do { if (!(x)) { std::fprintf(stderr, "failed: %s (%d)\n", #x, __LINE__); return 1; } } while (false)

int main(int argc, char **argv) {
    QCoreApplication app(argc, argv);
    app.setApplicationName("TeapotGridRewriteTest");
    QStandardPaths::setTestModeEnabled(true);
    qunsetenv("GEMINI_API_KEY");
    QTcpServer server;
    if (!server.listen(QHostAddress::LocalHost, 11434)) {
        std::fprintf(stderr, "fixture port busy; stop Ollama before running the standalone test\n");
        return 2;
    }
    int requests = 0, status = 200;
    bool hold = false;
    bool setupFixture = false, installedFixture = false, cloudTagFixture = false;
    QByteArray response = R"({"message":{"content":"A revised note."},"done":true})";
    QByteArray lastHeader;
    QJsonObject lastData;
    QObject::connect(&server, &QTcpServer::newConnection, &app, [&] {
        auto *socket = server.nextPendingConnection();
        const auto read = [&, socket] {
            auto bytes = socket->property("requestBuffer").toByteArray();
            bytes += socket->readAll();
            socket->setProperty("requestBuffer", bytes);
            const auto boundary = bytes.indexOf("\r\n\r\n");
            if (boundary < 0 || socket->property("handled").toBool()) return;
            const auto header = bytes.left(boundary);
            int length = header.startsWith("GET ") ? 0 : -1;
            for (const auto &line : header.split('\n')) {
                if (line.toLower().startsWith("content-length:"))
                    length = line.mid(15).trimmed().toInt();
            }
            if (length < 0 || bytes.size() - boundary - 4 < length) return;
            socket->setProperty("handled", true);
            ++requests;
            lastHeader = header;
            lastData = QJsonDocument::fromJson(bytes.mid(boundary + 4, length)).object();
            if (hold) return;
            const auto responseHeader = [&](qsizetype size, int code) {
                return "HTTP/1.1 " + QByteArray::number(code) + " Fixture\r\nContent-Type: application/json\r\nConnection: close\r\nContent-Length: "
                          + QByteArray::number(size) + "\r\n\r\n";
            };
            if (setupFixture && header.startsWith("GET /api/tags ")) {
                QByteArray catalog = R"({"models":[]})";
                if (cloudTagFixture)
                    catalog = R"({"models":[{"model":"qwen2.5:0.5b","size":700,"remote_host":"https://example.invalid","remote_model":"alias"}]})";
                if (installedFixture)
                    catalog = R"({"models":[{"name":"qwen2.5:0.5b","size":700}]})";
                socket->write(responseHeader(catalog.size(),status)+catalog);
            } else if (setupFixture && header.startsWith("POST /api/pull ") && status == 200) {
                const QByteArray first = QByteArray(R"({"status":"pulling abc","total":700,"completed":350})") + '\n';
                const QByteArray last = QByteArray(R"({"status":"verifying sha256 digest"})") + '\n' + R"({"status":"success"})";
                socket->write(responseHeader(first.size()+last.size(),200)+first);
                QTimer::singleShot(60,socket,[&,socket,last] {
                    installedFixture = true;
                    socket->write(last);
                    socket->disconnectFromHost();
                });
                return;
            } else {
                socket->write(responseHeader(response.size(),status) + response);
            }
            socket->disconnectFromHost();
        };
        QObject::connect(socket, &QTcpSocket::readyRead, &app, read);
        QObject::connect(socket, &QTcpSocket::disconnected, socket, &QObject::deleteLater);
        read();
    });

    RewriteService ai;
    QString result, error;
    QObject::connect(&ai, &RewriteService::completed, &app, [&](const QString &text) { result = text; });
    QObject::connect(&ai, &RewriteService::failed, &app, [&](const QString &why) { error = why; });
    ai.setMode(0);
    ai.start("Synthetic source.", ""); // no request without instruction
    CHECK(!error.isEmpty() && !ai.busy() && requests == 0);
    error.clear();
    ai.start("Synthetic source.", "Shorten it."); // no API key or approval; no network request
    CHECK(!error.isEmpty() && !ai.busy() && requests == 0);
    error.clear();
    ai.setMode(1);
    ai.setLocalSize(0);
    ai.start("Synthetic source.", "Shorten it.");
    CHECK(ai.busy());
    CHECK(until([&] { return !ai.busy(); }));
    CHECK(requests == 1 && result == "A revised note." && error.isEmpty());
    CHECK(lastHeader.startsWith("POST /api/chat ") && !lastHeader.toLower().contains("api-key"));
    CHECK(lastData.value("model").toString() == "qwen2.5:0.5b");
    const auto messages = lastData.value("messages").toArray();
    CHECK(messages.size() == 2);
    const auto userJson = messages.at(1).toObject().value("content").toString();
    const auto data = QJsonDocument::fromJson(userJson.toUtf8()).object();
    CHECK(data.value("instruction").toString() == "Shorten it.");
    CHECK(data.value("source_text").toString() == "Synthetic source.");

    // A held reply exercises cancellation and guards against applying stale content.
    result.clear();
    hold = true;
    ai.start("Another source.", "Keep facts.");
    CHECK(until([&] { return requests == 2; }));
    ai.cancel();
    CHECK(!ai.busy());
    until([] { return false; }, 120);
    CHECK(result.isEmpty() && error.isEmpty());

    hold = false;
    status = 404;
    ai.start("Third source.", "Shorten it.");
    CHECK(until([&] { return !ai.busy(); }));
    CHECK(requests == 3 && !error.isEmpty() && result.isEmpty());

    error.clear();
    status = 302;
    ai.start("Fourth source.", "Shorten it.");
    CHECK(until([&] { return !ai.busy(); }));
    CHECK(requests == 4 && !error.isEmpty() && result.isEmpty());

    error.clear();
    status = 200;
    response = R"({"message":{"content":"Incomplete"},"done_reason":"length"})";
    ai.start("Fifth source.", "Shorten it.");
    CHECK(until([&] { return !ai.busy(); }));
    CHECK(requests == 5 && !error.isEmpty() && result.isEmpty());
    RewriteService deadline(nullptr, 300, 180);
    deadline.setMode(1);
    QString timeoutError;
    QObject::connect(&deadline, &RewriteService::failed, &app, [&](const QString &why) { timeoutError = why; });
    hold = true;
    deadline.start("Timeout fixture.", "Shorten it.");
    CHECK(deadline.busy());
    CHECK(until([&] { return !deadline.busy(); }));
    CHECK(requests == 6 && timeoutError == RewriteService::tr("Время ожидания истекло. Попробуйте ещё раз или сократите запрос."));

    setupFixture = true;
    hold = false;
    status = 200;
    cloudTagFixture = true;
    ai.checkLocal();
    CHECK(ai.localState()=="checking");
    CHECK(until([&]{return ai.localState()=="missing";}));
    CHECK(lastHeader.startsWith("GET /api/tags ") && ai.localCanInstall() && !ai.localReady());
    status = 302;
    ai.checkLocal();
    CHECK(until([&]{return ai.localState()=="error";}));
    CHECK(!ai.localCanInstall() && !ai.localReady());
    status = 200;
    ai.checkLocal();
    CHECK(until([&]{return ai.localState()=="missing";}));
    cloudTagFixture = false;
    hold = true;
    const int beforePull = requests;
    ai.installLocalModel();
    CHECK(ai.localState()=="pulling" && ai.installPhase()=="downloading" && ai.installModel()=="qwen2.5:0.5b");
    CHECK(until([&]{return requests==beforePull+1;}));
    CHECK(lastHeader.startsWith("POST /api/pull ") && !lastHeader.toLower().contains("api-key"));
    CHECK(lastData.value("model").toString()=="qwen2.5:0.5b" && lastData.value("stream").toBool());
    CHECK(lastData.contains("insecure") && !lastData.value("insecure").toBool());
    ai.setLocalSize(1);
    CHECK(ai.localSize()==0);
    ai.cancelLocalInstall();
    CHECK(ai.localState()=="missing" && ai.localCanInstall() && !ai.localReady() && ai.installPhase()=="cancelled");
    hold = false;
    double greatestProgress = -1;
    QObject::connect(&ai, &RewriteService::localChanged, &app, [&]{
        if (ai.localBytesReceived()==350 && ai.localBytesTotal()==700)
            greatestProgress=qMax(greatestProgress,ai.localProgress());
    });
    ai.installLocalModel();
    CHECK(until([&]{return ai.localReady();}));
    CHECK(greatestProgress==.5 && !ai.localCanInstall() && lastHeader.startsWith("GET /api/tags "));
    CHECK(ai.installPhase()=="ready");
    ai.dismissLocalInstall();
    CHECK(ai.localReady() && ai.installPhase()=="idle" && ai.installModel().isEmpty());
    ai.setLocalSize(1);
    CHECK(until([&]{return ai.localState()=="missing";}));
    CHECK(!ai.localReady());
    server.close();
    ai.checkLocal();
    CHECK(until([&]{return ai.localState()=="unavailable";}));
    CHECK(!ai.localCanInstall());
    std::puts("Ollama setup loopback, installed-tag verification, progress, redirect, refusal and cancel checks passed.");

    std::puts("RewriteService validation, local payload, completion, cancellation, missing model, redirect, truncated-result and timeout checks passed.");
    return 0;
}

#include "LocaleText.h"
#include "Media.h"
#include <QEventLoop>
#include <QFile>
#include <QJsonDocument>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QRegularExpression>
#include <QTextDocumentFragment>
#include <QTimer>
#include <QXmlStreamReader>
#ifdef TG_TEST
#include "../tests/albumFixture.h"
#endif
using RE = QRegularExpression;

namespace {
QByteArray request(QUrl url, QString &error, int limit, QByteArray payload = {}, QString key = {}) {
#ifdef TG_TEST
    if (qEnvironmentVariableIsSet("TG_ALBUM"))
        return AlbumFixture::reply(url, error, limit, payload, key);
#endif
    QNetworkAccessManager client;
    QNetworkRequest req(url);
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                     QNetworkRequest::ManualRedirectPolicy);
    req.setHeader(QNetworkRequest::UserAgentHeader, "TeapotGrid/0.9");
    if (!key.isEmpty()) {
        req.setRawHeader("Authorization", "Bearer " + key.toUtf8());
        req.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");
    }
    auto rep = payload.isEmpty() ? client.get(req) : client.post(req, payload);
    QEventLoop loop;
    QTimer timer;
    timer.setSingleShot(true);
    QObject::connect(&timer, &QTimer::timeout, rep, &QNetworkReply::abort);
    QObject::connect(rep, &QNetworkReply::readyRead, rep, [=] {
        if (rep->bytesAvailable() > limit)
            rep->abort();
    });
    QObject::connect(rep, &QNetworkReply::finished, &loop, &QEventLoop::quit);
    timer.start(30000);
    if (!rep->isFinished())
        loop.exec();
    int code = rep->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    if (rep->error() != QNetworkReply::NoError || code != 200 || rep->bytesAvailable() > limit) {
        if (url.host() == "t.me" && (code == 403 || code == 404)) {
            error = code == 403
                ? QString(QtUiText("Telegram отклонил запрос (403). Проверьте доступ к посту в Telegram или сохраните фото и добавьте их вручную."))
                : QString(QtUiText("Пост не найден (404). Проверьте ссылку или выберите файлы."));
            return {};
        }
        error = QString(QtUiText("Не удалось загрузить %1 • HTTP %2 • %3"))
                    .arg(url.host())
                    .arg(code)
                    .arg(rep->errorString());
        return {};
    }
    return rep->readAll();
}
} // namespace
QString Media::postPath(QString input) {
    auto m =
        RE(R"(^https://t\.me/(?:s/)?([A-Za-z][A-Za-z0-9_]{2,31})/([1-9]\d{0,10})/?(?:\?[^#]*)?$)")
            .match(input.trimmed());
    if (!m.hasMatch() || m.captured(1) == "share")
        return {};
    return m.captured(1) + "/" + m.captured(2);
}
Map Media::parse(const QString &html) {
    QStringList urls;
    auto tags = RE(R"(<(?:a|div)\b[^>]*\btgme_widget_message_photo_wrap\b[^>]*>)",
                   RE::CaseInsensitiveOption)
                    .globalMatch(html);
    while (tags.hasNext()) {
        QString tag = tags.next().captured();
        QString u =
            RE(R"rx(background-image\s*:\s*url\(\s*(?:'|"|&quot;|&#39;)?(https://[^'")\s]+))rx")
                .match(tag)
                .captured(1);
        u.replace("&amp;", "&");
        u.remove(RE("(&quot;|&#39;)$"));
        QUrl url(u);
        if (!url.isValid() || url.port() != -1 || !url.userInfo().isEmpty() ||
            !(url.host().endsWith(".cdn-telegram.org") ||
              url.host().endsWith(".telegram-cdn.org") || url.host().endsWith(".telesco.pe") ||
              url.host() == "t.me"))
            return {{"error", QtUiText("Неподдерживаемая ссылка на фото. Альбом не добавлен.")}};
        if (!urls.contains(u))
            urls << u;
    }
    if (urls.size() > 10)
        return {{"error", QtUiText("Слишком много фото для одного сообщения.")}};
    QStringList parts;
    auto blocks =
        RE(R"(<div[^>]*class=["'][^"']*\btgme_widget_message_text\b[^"']*["'][^>]*>(.*?)</div>)",
           RE::DotMatchesEverythingOption)
            .globalMatch(html);
    while (blocks.hasNext()) {
        auto t = QTextDocumentFragment::fromHtml(blocks.next().captured(1)).toPlainText().trimmed();
        if (!t.isEmpty() && !parts.contains(t))
            parts << t;
    }
    if (urls.isEmpty() && parts.isEmpty())
        return {{"error", QtUiText("Пост закрыт, недоступен или пуст. Можно добавить файлы вручную.")}};
    return {{"urls", urls}, {"post", parts.join("\n")}};
}
Map Media::fetch(QString link, QString temp) {
    QString path = postPath(link), error;
    if (path.isEmpty())
        return {{"error", QtUiText("Нужна публичная ссылка вида https://t.me/канал/123")}};
    auto html = request(QUrl("https://t.me/" + path + "?embed=1&mode=tme"), error, 4000000);
    if (!error.isEmpty())
        return {{"error", error}};
    auto result = parse(QString::fromUtf8(html));
    QStringList paths;
    for (QString url : result["urls"].toStringList()) {
        auto bytes = request(QUrl(url), error, 24000000);
        if (!error.isEmpty())
            return {{"error", error}};
        QFile f(temp + "/" + QString::number(paths.size()) + ".jpg");
        if (bytes.isEmpty() || !f.open(QIODevice::WriteOnly) || f.write(bytes) != bytes.size())
            return {{"error", QtUiText("Не удалось получить весь альбом.")}};
        paths << f.fileName();
    }
    result["paths"] = paths;
    return result;
}

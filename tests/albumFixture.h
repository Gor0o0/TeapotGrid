#pragma once
#ifndef TG_TEST
#error Offline album fixture requires TG_TEST
#endif
#include <QDir>
#include <QFile>
#include <QUrl>

// Only known, synthetic responses. Never fall back to the network, including on error.
namespace AlbumFixture {
inline QByteArray reply(const QUrl &url, QString &error, int limit, const QByteArray &body,
                        const QString &key) {
    if (!body.isEmpty() || !key.isEmpty()) {
        error = "Fixture rejects authenticated requests and POST";
        return {};
    }
    const auto address = url.toString();
    const QString post = "https://t.me/TeapotGridFixture/";
    const QString suffix = "?embed=1&mode=tme";
    const QString cdn = "https://cdn1.cdn-telegram.org/file/tg-fixture-";
    QByteArray bytes;
    if (address == post + "101" + suffix) {
        bytes = R"HTML(<html><body>
<div class="tgme_widget_message" data-post="TeapotGridFixture/101">
 <div class="tgme_widget_message_grouped_wrap js-message_grouped_wrap">
  <a class="tgme_widget_message_photo_wrap grouped_media_wrap" style="background-image:url('https://cdn1.cdn-telegram.org/file/tg-fixture-9.jpg')"></a>
  <a class="tgme_widget_message_photo_wrap grouped_media_wrap" style="background-image: url(&quot;https://cdn1.cdn-telegram.org/file/tg-fixture-2.jpg?x=4&amp;y=5&quot;)"></a>
  <a class="tgme_widget_message_photo_wrap grouped_media_wrap" style="background-image:url('https://cdn1.cdn-telegram.org/file/tg-fixture-4.jpg')"></a>
 </div>
 <div class="tgme_widget_message_text js-message_text"><b>Смена сезонов</b><br>Лес &amp; озёра</div>
</div></body></html>)HTML";
    } else if (address == post + "102" + suffix) {
        bytes = R"HTML(<div class="tgme_widget_message" data-post="TeapotGridFixture/102">
<a class="tgme_widget_message_photo_wrap" style="background-image:url('https://cdn1.cdn-telegram.org/file/tg-fixture-7.jpg')"></a>
<div class="tgme_widget_message_text js-message_text">Новая серия</div></div>)HTML";
    } else if (address == post + "103" + suffix) {
        bytes = R"HTML(<div class="tgme_widget_message_text">Не добавлять</div>
<a class="tgme_widget_message_photo_wrap" style="background-image:url('https://cdn1.cdn-telegram.org/file/tg-fixture-9.jpg')"></a>
<a class="tgme_widget_message_photo_wrap" style="background-image:url('https://cdn1.cdn-telegram.org/file/tg-fixture-missing.jpg')"></a>)HTML";
    } else if (address == post + "104" + suffix) {
        bytes = "<html><body>Empty post</body></html>";
    } else {
        const QStringList names{"9.jpg","2.jpg?x=4&y=5","4.jpg","7.jpg"};
        for (const auto &name : names) {
            if (address != cdn + name) continue;
            QFile file(QDir::current().filePath("album-art/" + name.section('?',0,0)));
            if (file.open(QIODevice::ReadOnly)) bytes = file.read(limit + 1);
        }
    }
    if (bytes.isEmpty() || bytes.size() > limit) {
        error = "Тестовый ответ недоступен";
        return {};
    }
    qInfo() << "OFFLINE" << address << bytes.size();
    return bytes;
}
} // namespace AlbumFixture

#pragma once
#include <QImage>

inline bool publicJsonFixture(const QUrl &u,Download &d) {
    if(!qEnvironmentVariableIsSet("TG_PUBLIC_POST"))return false;
    const auto host=u.host();
    const auto path=u.path();
    const auto uri=QUrlQuery(u).queryItemValue("uris",QUrl::FullyDecoded);
    d.status=200; d.verified=true; d.mime="application/json";
    if(host=="public.api.bsky.app" && path.endsWith("resolveHandle"))
        d.body=R"({"did":"did:plc:aaaaaaaaaaaaaaaaaaaaaaaa"})";
    else if(host=="public.api.bsky.app" && path.endsWith("getPosts")) {
        QJsonObject embed{{"$type",uri.endsWith("/video") ? "app.bsky.embed.video#view":"app.bsky.embed.images#view"},
            {"images",QJsonArray{QJsonObject{{"fullsize","https://cdn.bsky.app/red.jpg"}},
                     QJsonObject{{"fullsize","https://cdn.bsky.app/missing.jpg"},{"thumb","https://cdn.bsky.app/blue.jpg"}}}}};
        if(uri.endsWith("/unsafe"))
            embed["images"]=QJsonArray{QJsonObject{{"fullsize","https://local.example.org/blue.jpg"}}};
        d.body=QJsonDocument(QJsonObject{{"posts", QJsonArray{QJsonObject{
            {"uri",uri},{"author",QJsonObject{{"handle","example.bsky.social"}}},{"record",QJsonObject{{"text","Blue sky fixture"}}},{"embed",embed}}}}}).toJson();
    } else if(host=="mastodon.social") {
        d.body=R"({"id":"1234","visibility":"public","account":{"acct":"example_user"},"content":"<p>Mastodon <b>post</b></p>","media_attachments":[{"type":"video","url":"https://files.mastodon.social/ignore.mp4"},{"type":"image","url":"https://files.mastodon.social/red.jpg"}]})";
    } else if(host=="commons.wikimedia.org") {
        d.body=R"({"query":{"pages":[{"imageinfo":[{"mime":"image/jpeg","url":"https://upload.wikimedia.org/blue.jpg","extmetadata":{"Artist":{"value":"<i>A. Artist</i>"},"LicenseShortName":{"value":"CC BY 4.0"},"ImageDescription":{"value":"An image"}}}]}]}})";
    } else {d.status=404;d.body="{}";}
    return true;
}
inline bool publicPhotoFixture(const QUrl &u,Download &d) {
    if(!qEnvironmentVariableIsSet("TG_PUBLIC_POST"))return false;
    d.verified=true; d.mime="image/jpeg";
    if(u.path().endsWith("/missing.jpg")) {d.status=503;return true;}
    d.status=200;
    QImage img(100,80,QImage::Format_RGB32);
    img.fill(u.path().endsWith("/red.jpg")?QColor("#da1222"):QColor("#253adc"));
    QBuffer b(&d.body);b.open(QIODevice::WriteOnly);img.save(&b,"JPEG");
    return true;
}

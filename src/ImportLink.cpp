#include "LocaleText.h"
#ifdef _WIN32
#include <winsock2.h>
#else
#include <netinet/in.h>
#include <sys/socket.h>
#endif
#include <curl/curl.h>
#include "ImportLink.h"
#include "Media.h"
#include "XPost.h"
#include <QBuffer>
#include <QElapsedTimer>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QTextDocumentFragment>
#include <QUrlQuery>
#include <QEventLoop>
#include <QHostInfo>
#include <QImageReader>
#include <QNetworkInterface>
#include <QRegularExpression>
#include <QTemporaryFile>
#include <QTimer>
#include <QtEndian>
#include <memory>

namespace ImportLink {
QString normalized(const QString &input) {
    const auto s=input.trimmed();
    if(s.size()>4096 || s.contains('\\') || s.contains(QRegularExpression("[\\x00-\\x20\\x7f]")))return {};
    // ASCII DNS authorities only. Reject numeric hosts (including abbreviated IPs),
    // credentials, escapes, local names and alternate ports before any DNS lookup.
    static const QRegularExpression re(
        R"(\Ahttps://((?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63})(?::443)?(?=[/?#]|\z))",
        QRegularExpression::CaseInsensitiveOption);
    auto m=re.match(s);
    if(!m.hasMatch() || m.capturedLength(1)>253)return {};
    auto host=m.captured(1).toLower();
    if(QHostAddress(host).protocol()!=QAbstractSocket::UnknownNetworkLayerProtocol)return {};
    for(const auto &zone:{"local","localhost","localdomain","lan","home","internal","corp","arpa","onion","invalid","test","example"})
        if(host.endsWith("."+QString(zone)))return {};
    auto at=s.mid(m.capturedEnd()).section('#',0,0);
    const auto link="https://"+host+at;
    const QUrl u(link,QUrl::StrictMode);
    if(!u.isValid() || u.host()!=host || u.authority()!=host)return {};
    return link;
}
static bool atHost(const QString &host,const QString &domain) {
    return host==domain || host.endsWith("."+domain);
}
static const QRegularExpression skyPath(R"(\A/profile/([a-zA-Z0-9.:-]{1,253})/post/([a-zA-Z0-9._~:-]{1,80})/?\z)");
static const QRegularExpression mastoPath(R"(\A/@([a-zA-Z0-9_]{1,64})/([1-9][0-9]{0,20})/?\z)");
static const QRegularExpression commonsPath(R"(\A/wiki/(File:[^\r\n/]{1,500})\z)");
static const QRegularExpression didPattern(R"(\Adid:(?:plc:[a-z2-7]{24}|web:[a-zA-Z0-9.-]{1,245})\z)");
static const QRegularExpression handlePattern(R"(\A(?=.{1,253}\z)(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z][a-zA-Z0-9-]{0,62}\z)");
QString label(const QString &kind) {
    if(kind=="bluesky")return "Bluesky";
    if(kind=="mastodon")return "Mastodon";
    if(kind=="commons")return "Wikimedia Commons";
    if(kind=="local-pinterest")return "Pinterest";
    if(kind=="local-instagram")return "Instagram";
    if(kind=="local-threads")return "Threads";
    if(kind=="local-reddit")return "Reddit";
    if(kind=="local-flickr")return "Flickr";
    if(kind=="local-vk")return "ВКонтакте";
    if(kind=="local-facebook")return "Facebook";
    if(kind=="local-tiktok")return "TikTok";
    return {};
}
QString source(const QString &input) {
    if(input.trimmed().isEmpty())return "empty";
    const auto link=normalized(input);
    if(link.isEmpty())return "invalid";
    const auto host=QUrl(link).host();
    const QUrl url(link);
    const auto path=url.path();
    if(host=="bsky.app" && skyPath.match(path).hasMatch()) {
        const auto who=skyPath.match(path).captured(1);
        if(didPattern.match(who).hasMatch() || handlePattern.match(who).hasMatch())return "bluesky";
    }
    if((host=="mastodon.social" || host=="mastodon.online") && mastoPath.match(path).hasMatch())return "mastodon";
    if(host=="commons.wikimedia.org" && commonsPath.match(path).hasMatch())return "commons";
    if(atHost(host,"pinterest.com") || atHost(host,"pinterest.de") || atHost(host,"pinterest.co.uk") || host=="pin.it")return "local-pinterest";
    if(atHost(host,"instagram.com"))return "local-instagram";
    if(atHost(host,"threads.net") || atHost(host,"threads.com"))return "local-threads";
    if(atHost(host,"reddit.com") || host=="redd.it")return "local-reddit";
    if(atHost(host,"flickr.com") || host=="flic.kr")return "local-flickr";
    if(atHost(host,"vk.com") || atHost(host,"vk.ru"))return "local-vk";
    if(atHost(host,"facebook.com") || host=="fb.me")return "local-facebook";
    if(atHost(host,"tiktok.com"))return "local-tiktok";

    if(host=="t.me" && !Media::postPath(link).isEmpty())return "telegram";
    if(!XPost::statusId(link).isEmpty())return "x";
    // Never route malformed post links or provider endpoints through the generic loader.
    for(const auto &site:{"t.me","telegram.me","telegram.org","telegram.dog","x.com","twitter.com",
                          "t.co","fxtwitter.com","vxtwitter.com","fixupx.com","fixvx.com",
                          "instagram.com","facebook.com","fb.me","vk.com","vk.ru","threads.net",
                          "threads.com","tiktok.com","bsky.app","mastodon.social","mastodon.online","commons.wikimedia.org",
                          "reddit.com","youtube.com","youtu.be"}){
        const QString domain(site);
        if(host==domain || host.endsWith("."+domain) || host.startsWith(domain+"."))return "unsupported";
    }
    return "image";
}

bool publicIPv4(const QHostAddress &address) {
    if(address.protocol()!=QAbstractSocket::IPv4Protocol)return false;
    const quint32 ip=address.toIPv4Address();
    // Exclude non-global, documentation, transition, multicast, shared, reserved
    // and infrastructure ranges even if a resolver returns them for a public name.
    struct Net { quint32 base; unsigned prefix; };
    static constexpr Net denied[]={
        {0x00000000,8}, {0x0a000000,8}, {0x64400000,10}, {0x7f000000,8},
        {0xa83f8110,32}, {0xa9fe0000,16}, {0xac100000,12}, {0xc0000000,24},
        {0xc0000200,24}, {0xc01fc400,24}, {0xc034c100,24}, {0xc0586300,24},
        {0xc0a80000,16}, {0xc0af3000,24}, {0xc6120000,15}, {0xc6336400,24},
        {0xcb007100,24}, {0xe0000000,3}
    };
    for(auto n:denied)
        if((ip & (0xffffffffu << (32-n.prefix)))==n.base)return false;
    return true;
}
namespace {
constexpr int byteLimit=12*1024*1024;
struct Download {
    QHostAddress pin;
    QByteArray body;
    QString mime,error;
    long status=0;
    bool verified=false;
    bool matches(const QHostAddress &address,int port) const {
        return port==443 && publicIPv4(address) && address==pin;
    }
};
QHostAddress selectAddress(const QList<QHostAddress> &addresses, const QList<QHostAddress> &local={}) {
    QHostAddress choice;
    for(const auto &address:addresses) {
        if(address.protocol()!=QAbstractSocket::IPv4Protocol)continue;
        if(!publicIPv4(address) || local.contains(address))return {};
        if(choice.isNull())choice=address;
    }
    return choice;
}
QHostAddress resolve(const QString &host) {
    QEventLoop loop;
    QTimer deadline;
    deadline.setSingleShot(true);
    QObject::connect(&deadline,&QTimer::timeout,&loop,&QEventLoop::quit);
    QHostAddress ip;
    int id=QHostInfo::lookupHost(host,&loop,[&](const QHostInfo &info){
        if(info.error()==QHostInfo::NoError)ip=selectAddress(info.addresses(),QNetworkInterface::allAddresses());
        loop.quit();
    });
    deadline.start(3000);
    loop.exec();
    if(!deadline.isActive()){
        QHostInfo::abortHostLookup(id);
        return {};
    }
    return ip;
}
curl_socket_t openSocket(void *ctx,curlsocktype purpose,struct curl_sockaddr *dest) {
    auto &d=*static_cast<Download*>(ctx);
    if(purpose!=CURLSOCKTYPE_IPCXN || dest->family!=AF_INET || dest->socktype!=SOCK_STREAM ||
       dest->addrlen!=sizeof(sockaddr_in))return CURL_SOCKET_BAD;
    const auto *v4=reinterpret_cast<const sockaddr_in*>(&dest->addr);
    if(!d.matches(QHostAddress(ntohl(v4->sin_addr.s_addr)),ntohs(v4->sin_port)))return CURL_SOCKET_BAD;
    return ::socket(dest->family,dest->socktype,dest->protocol);
}
int beforeRequest(void *ctx,char *remote,char *local,int port,int) {
    auto &d=*static_cast<Download*>(ctx);
    d.verified=remote && local && QHostAddress(QString::fromLatin1(local))!=d.pin &&
               d.matches(QHostAddress(QString::fromLatin1(remote)),port);
    return d.verified ? CURL_PREREQFUNC_OK : CURL_PREREQFUNC_ABORT;
}
size_t collect(char *data,size_t size,size_t n,void *ctx) {
    auto &d=*static_cast<Download*>(ctx);
    if(!d.verified || size!=1 || n>size_t(byteLimit-d.body.size())){
        d.error=QtUiText("Ответ слишком большой или адрес не подтверждён.");
        return 0;
    }
    d.body.append(data,qsizetype(n));
    return n;
}

void transfer(const QUrl &url,Download &d,long limitMs=12000) {
    static const bool ready=curl_global_init(CURL_GLOBAL_DEFAULT)==CURLE_OK;
    if(!ready)return;
    d.pin=resolve(url.host());
    if(d.pin.isNull()){
        d.error=QtUiText("Не удалось подтвердить публичный IPv4-адрес сайта.");
        return;
    }
    // Keep the DNS name in the URL for Host, SNI and certificate verification.
    // One fresh handle, one pinned address, no redirects, no system/env proxies.
    auto mapping=url.host().toLatin1()+":443:"+d.pin.toString().toLatin1();
    std::unique_ptr<curl_slist,decltype(&curl_slist_free_all)> pins(
        curl_slist_append(nullptr,mapping.constData()),curl_slist_free_all);
    std::unique_ptr<CURL,decltype(&curl_easy_cleanup)> handle(curl_easy_init(),curl_easy_cleanup);
    if(!pins || !handle)return;
    auto h=handle.get();
    auto encoded=url.toEncoded(QUrl::FullyEncoded);
    auto set=[&](CURLoption opt,auto val){return curl_easy_setopt(h,opt,val)==CURLE_OK;};
    if(!set(CURLOPT_URL,encoded.constData()) || !set(CURLOPT_PROTOCOLS_STR,"https") ||
       !set(CURLOPT_PROXY,"") || !set(CURLOPT_FOLLOWLOCATION,0L) ||
       !set(CURLOPT_IPRESOLVE,long(CURL_IPRESOLVE_V4)) || !set(CURLOPT_RESOLVE,pins.get()) ||
       !set(CURLOPT_OPENSOCKETFUNCTION,openSocket) || !set(CURLOPT_OPENSOCKETDATA,&d) ||
       !set(CURLOPT_PREREQFUNCTION,beforeRequest) || !set(CURLOPT_PREREQDATA,&d) ||
       !set(CURLOPT_SSL_VERIFYPEER,1L) || !set(CURLOPT_SSL_VERIFYHOST,2L) ||
       !set(CURLOPT_HTTP_VERSION,long(CURL_HTTP_VERSION_1_1)) ||
       !set(CURLOPT_CONNECTTIMEOUT_MS,4500L) || !set(CURLOPT_TIMEOUT_MS,limitMs) ||
       !set(CURLOPT_NOSIGNAL,1L) || !set(CURLOPT_USERAGENT,"TeapotGrid/0.10.16") ||
       !set(CURLOPT_MAXFILESIZE_LARGE,curl_off_t(byteLimit)) ||
       !set(CURLOPT_WRITEFUNCTION,collect) || !set(CURLOPT_WRITEDATA,&d))return;
    const auto rc=curl_easy_perform(h);
    curl_easy_getinfo(h,CURLINFO_RESPONSE_CODE,&d.status);
    char *mime=nullptr;
    if(curl_easy_getinfo(h,CURLINFO_CONTENT_TYPE,&mime)==CURLE_OK && mime)
        d.mime=QString::fromLatin1(mime);
    if(rc==CURLE_OPERATION_TIMEDOUT)d.error=QtUiText("Истекло время ожидания сайта.");
    else if(rc==CURLE_FILESIZE_EXCEEDED)d.error=QtUiText("Файл больше 12 МиБ.");
    else if(rc==CURLE_PEER_FAILED_VERIFICATION)d.error=QtUiText("Не удалось проверить сертификат сайта.");
    else if(rc!=CURLE_OK && d.error.isEmpty())d.error=QtUiText("Не удалось загрузить файл по HTTPS.");
}
#ifdef TG_TEST
#include "../tests/urlFixture.h"
#include "../tests/publicPostFixture.h"
#endif
QString validate(Download &d,QByteArray &format) {
    if(d.status>=300 && d.status<400)return QtUiText("Сайт перенаправляет запрос. Нужна конечная ссылка на файл.");
    if(d.status>=400)return QString(QtUiText("Сайт не выдал файл (HTTP %1). Выберите локальную копию.")).arg(d.status);
    if(!d.error.isEmpty())return d.error;
    if(!d.verified || d.status!=200)return QtUiText("Не удалось подтвердить загрузку по HTTPS.");
    if(d.body.isEmpty() || d.body.size()>byteLimit)return QtUiText("Файл пуст или превышает 12 МиБ.");
    const auto mime=d.mime.section(';',0,0).trimmed().toLower();
    if(mime=="image/jpeg")format="jpeg";
    else if(mime=="image/png")format="png";
    else if(mime=="image/webp")format="webp";
    else return QtUiText("Нужна прямая ссылка на PNG, JPEG или WebP. Страницы и видео не загружаются.");
    QBuffer buffer(&d.body);
    buffer.open(QIODevice::ReadOnly);
    QImageReader reader(&buffer,format);
    reader.setAutoDetectImageFormat(false);
    const QSize size=reader.size();
    if(size.isEmpty())return QtUiText("Содержимое не соответствует формату изображения.");
    if(size.width()>16000 || size.height()>16000 || qint64(size.width())*size.height()>24000000)
        return QtUiText("Изображение превышает 24 Мп или 16 000 пикселей по стороне.");
    if(format=="webp" && reader.imageCount()>1)return QtUiText("Нужна статичная картинка без анимации.");
    if(format=="png") {
        for(qsizetype pos=8;pos+12<=d.body.size();){
            const auto type=d.body.mid(pos+4,4);
            if(type=="IDAT")break;
            if(type=="acTL")return QtUiText("Нужна статичная картинка без анимации.");
            const auto len=qFromBigEndian<quint32>(d.body.constData()+pos);
            pos+=qsizetype(len)+12;
        }
    }
    auto decoded=reader.read();
    if(decoded.isNull() || decoded.size()!=size)return QtUiText("Не удалось декодировать изображение.");
    return {};
}
}
namespace {
using Pair=QPair<QString,QString>;
QString plain(const QString &html) {
    return QTextDocumentFragment::fromHtml(html.left(16000)).toPlainText().trimmed().left(5000);
}
QUrl api(const QString &base, const QList<Pair> &params) {
    QUrl u(base);
    QUrlQuery q;
    for(const auto &[key,value]:params) q.addQueryItem(key,value);
    u.setQuery(q);
    return u;
}
QJsonObject object(const QUrl &url,QString &error) {
    Download d;
#ifdef TG_TEST
    if(!publicJsonFixture(url,d))
#endif
        transfer(url,d,8500);
    if(!d.verified || d.status!=200 || !d.error.isEmpty()) {
        error=d.status==429 ? QtUiText("Сервис временно ограничил запросы. Попробуйте позже.") :
              (d.status==401 || d.status==403 || d.status==404) ? QtUiText("Пост недоступен. Проверьте, что он открыт и ссылка верна.") :
              QtUiText("Сервис не ответил. Повторите позже или добавьте файлы.");
        return {};
    }
    auto j=QJsonDocument::fromJson(d.body);
    if(!j.isObject())error=QtUiText("Сервис не вернул данные открытого поста.");
    return j.object();
}
using Hosts=QStringList;
bool permitted(const QString &u,const Hosts &hosts) {
    const auto clean=normalized(u);
    return !clean.isEmpty() && hosts.contains(QUrl(clean).host());
}
Map saveImage(const QUrl &url,const QString &root,long limitMs,long *http=nullptr) {
    Download d;
#ifdef TG_TEST
    if(publicPhotoFixture(url,d)) {}
    else if(qEnvironmentVariableIsSet("TG_URL") || qEnvironmentVariableIsSet("TG_X"))fixtureTransfer(url,d);
    else
#endif
    transfer(url,d,limitMs);
    if(http)*http=d.status;
    QByteArray format;
    auto problem=validate(d,format);
    if(!problem.isEmpty())return {{"error",problem}};
    QTemporaryFile file(root+"/Image-XXXXXX."+QString::fromLatin1(format=="jpeg"?"jpg":format));
    if(!file.open() || file.write(d.body)!=d.body.size() || !file.flush())
        return {{"error",QtUiText("Не удалось сохранить изображение во временную папку.")}};
    file.setAutoRemove(false);
    return {{"path",file.fileName()}};
}
}
Map post(const QString &input,const QString &root) {
    const auto kind=source(input);
    const QUrl page(normalized(input));
    Hosts mediaHosts;
    QList<Pair> photos;
    QString error, caption, authorName, licenseName;
    if(kind=="bluesky") {
        const auto match=skyPath.match(page.path());
        auto actor=match.captured(1);
        if(!didPattern.match(actor).hasMatch())
            actor=object(api("https://public.api.bsky.app/xrpc/com.atproto.identity.resolveHandle",{{"handle",actor}}),
                         error)["did"].toString();
        if(!error.isEmpty())return {{"error",error}};
        if(!didPattern.match(actor).hasMatch())return {{"error",QtUiText("Не найден открытый профиль Bluesky.")}};
        const auto uri="at://"+actor+"/app.bsky.feed.post/"+match.captured(2);
        const auto j=object(api("https://public.api.bsky.app/xrpc/app.bsky.feed.getPosts",{{"uris",uri}}),error);
        if(!error.isEmpty())return {{"error",error}};
        const auto records=j["posts"].toArray();
        const auto p=records.isEmpty() ? QJsonObject() : records[0].toObject();
        if(p["uri"].toString()!=uri)return {{"error",QtUiText("Открытый пост Bluesky не найден.")}};
        caption=p["record"].toObject()["text"].toString().left(10000);
        const auto h=p["author"].toObject()["handle"].toString();
        if(handlePattern.match(h).hasMatch())authorName="@"+h;
        auto embed=p["embed"].toObject();
        if(embed["$type"].toString()=="app.bsky.embed.recordWithMedia#view")embed=embed["media"].toObject();
        if(embed["$type"].toString()=="app.bsky.embed.images#view")
            for(const auto &v:embed["images"].toArray()) {
                const auto o=v.toObject();
                photos.append({o["fullsize"].toString(),o["thumb"].toString()});
            }
        mediaHosts={"cdn.bsky.app"};
    } else if(kind=="mastodon") {
        const auto h=page.host();
        const auto match=mastoPath.match(page.path());
        const auto id=match.captured(2);
        const auto p=object(QUrl("https://"+h+"/api/v1/statuses/"+id),error);
        if(!error.isEmpty())return {{"error",error}};
        const auto author=p["account"].toObject()["acct"].toString();
        if(p["id"].toString()!=id || p["visibility"].toString()!="public" ||
           (author.compare(match.captured(1),Qt::CaseInsensitive)!=0 &&
            author.compare(match.captured(1)+"@"+h,Qt::CaseInsensitive)!=0))
            return {{"error",QtUiText("Нужна ссылка на открытый пост этого автора в Mastodon.")}};
        authorName="@"+author;
        caption=plain(p["content"].toString());
        for(const auto &v:p["media_attachments"].toArray()) {
            const auto o=v.toObject();
            if(o["type"].toString()=="image")photos.append({o["url"].toString(),o["preview_url"].toString()});
        }
        mediaHosts={h,"files."+h,"static-cdn."+h};
    } else if(kind=="commons") {
        const auto title=commonsPath.match(page.path()).captured(1).replace('_',' ');
        const auto j=object(api("https://commons.wikimedia.org/w/api.php",
           {{"action","query"},{"format","json"},{"formatversion","2"},{"prop","imageinfo"},
            {"iiprop","url|mime|extmetadata"},{"iiurlwidth","1920"},
            {"iiextmetadatafilter","Artist|ImageDescription|LicenseShortName"},{"titles",title}}),error);
        if(!error.isEmpty())return {{"error",error}};
        const auto pages=j["query"].toObject()["pages"].toArray();
        const auto info=pages.isEmpty()?QJsonArray():pages[0].toObject()["imageinfo"].toArray();
        if(info.isEmpty())return {{"error",QtUiText("Файл не найден в Wikimedia Commons.")}};
        const auto p=info[0].toObject();
        if(!QStringList{"image/jpeg","image/png","image/webp"}.contains(p["mime"].toString()))
            return {{"error",QtUiText("Commons: нужен статичный JPEG, PNG или WebP.")}};
        const auto meta=p["extmetadata"].toObject();
        const auto field=[&](QString k){return plain(meta[k].toObject()["value"].toString());};
        const auto desc=field("ImageDescription"), author=field("Artist"), license=field("LicenseShortName");
        authorName=author;
        licenseName=license;
        caption=(desc.isEmpty()?title.mid(5):desc)+QtUiText("\n\nИсточник: ")+page.adjusted(QUrl::RemoveQuery).toString();
        if(!author.isEmpty())caption+=QtUiText("\nАвтор: ")+author;
        if(!license.isEmpty())caption+=QtUiText("\nЛицензия: ")+license;
        photos.append({p["url"].toString(),p["thumburl"].toString()});
        mediaHosts={"upload.wikimedia.org"};
    } else return {{"error",QtUiText("Источник не поддерживает импорт по ссылке.")}};
    if(photos.isEmpty())return {{"error",QtUiText("В открытом посте нет отдельных фотографий. Видео и обложки чужих ссылок не импортируются.")}};
    if(photos.size()>10)return {{"error",QtUiText("В посте больше 10 изображений. Выберите нужные файлы вручную.")}};
    QElapsedTimer elapsed;
    elapsed.start();
    QStringList paths;
    int lowerResolution=0;
    for(const auto &[main,preview]:photos) {
        const auto tryUrl=[&](const QString &raw,long *status) -> Map {
            if(!permitted(raw,mediaHosts))return {{"error",QtUiText("Неподдерживаемый медиасервер.")}};
            const auto left=38000-elapsed.elapsed();
            if(left<1000)return {{"error",QtUiText("Истекло время загрузки поста.")}};
            return saveImage(QUrl(normalized(raw)),root,long(qMin<qint64>(7000,left)),status);
        };
        long status=0;
        auto r=tryUrl(main,&status);
        if(r.contains("error") && preview!=main && permitted(main,mediaHosts) &&
           (status==0 || status==200 || status>=500)) {
            r=tryUrl(preview,nullptr);
            if(!r.contains("error"))++lowerResolution;
        }
        if(r.contains("error")) {
            for(const auto &f:paths)QFile::remove(f);
            return {{"error",QtUiText("Не удалось добавить весь пост: ")+r["error"].toString()}};
        }
        paths << r["path"].toString();
    }
    return {{"paths",paths},{"post",caption},{"previewCount",lowerResolution},
            {"sourceUrl",page.adjusted(QUrl::RemoveQuery).toString()},
            {"author",authorName},{"license",licenseName}};
}
Map download(const QString &input,const QString &root) {
    if(source(input)!="image")return {{"error",QtUiText("Нужна HTTPS-ссылка на изображение с публичного сайта.")}};
    return saveImage(QUrl(normalized(input),QUrl::StrictMode),root,12000);
}
}

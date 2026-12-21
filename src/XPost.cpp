#include "LocaleText.h"
#include "XPost.h"
#include <QBuffer>
#include <QElapsedTimer>
#include <QEventLoop>
#include <QFile>
#include <QImageReader>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QRegularExpression>
#include <QTemporaryDir>
#include <QTimer>

QString XPost::statusId(const QString &input) {
    static const QRegularExpression link(
        R"(\Ahttps://(?:(?:www|mobile)\.)?(?:x\.com|twitter\.com)/(?:[a-z0-9_]{1,15}|i/web)/status/([1-9][0-9]{0,19})(?:/photo/[1-4])?/?(?:\?[a-z0-9._%&=+-]{0,250})?\z)",
        QRegularExpression::CaseInsensitiveOption);
    const auto id=link.match(input.trimmed()).captured(1);
    bool valid=false;
    id.toULongLong(&valid);
    return valid ? id : QString();
}

namespace {
struct Reply {
    int status=0;
    QByteArray data;
    QString error;
};
#ifdef TG_TEST
#include "../tests/xFixture.h"
#endif
struct Budget {
    QElapsedTimer clock;
    int bytes=56*1024*1024;
    int until=0;
};
Reply request(const QUrl &url, int cap, Budget &budget) {
    const int ms=qMin(4000,budget.until-int(budget.clock.elapsed()));
    cap=qMin(cap,budget.bytes);
    if (ms<=0 || cap<=0) return {0,{},QtUiText("исчерпан лимит загрузки")};
#ifdef TG_TEST
    if(qEnvironmentVariableIsSet("TG_X")) return fixture(url);
#endif
    QNetworkAccessManager net;
    QNetworkRequest req(url);
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute,QNetworkRequest::ManualRedirectPolicy);
    req.setAttribute(QNetworkRequest::CookieLoadControlAttribute,QNetworkRequest::Manual);
    req.setAttribute(QNetworkRequest::CookieSaveControlAttribute,QNetworkRequest::Manual);
    req.setAttribute(QNetworkRequest::AuthenticationReuseAttribute,QNetworkRequest::Manual);
    req.setRawHeader("User-Agent","TeapotGrid/0.10.15");
    req.setRawHeader("Accept-Encoding","identity");
    auto reply=net.get(req);
    QEventLoop loop;
    QTimer timeout;
    timeout.setSingleShot(true);
    bool large=false;
    QObject::connect(&timeout,&QTimer::timeout,reply,&QNetworkReply::abort);
    QObject::connect(reply,&QNetworkReply::readyRead,&loop,[&]{
        if(reply->bytesAvailable()>cap){large=true;reply->abort();}
    });
    QObject::connect(reply,&QNetworkReply::finished,&loop,&QEventLoop::quit);
    timeout.start(ms);
    if(!reply->isFinished())loop.exec();
    Reply out;
    out.status=reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    if (reply->isReadable()) out.data=reply->read(cap+1);
    if (!out.status && (reply->error()==QNetworkReply::ContentAccessDenied ||
        reply->error()==QNetworkReply::AuthenticationRequiredError ||
        reply->error()==QNetworkReply::ProxyAuthenticationRequiredError))
        out.status=403;
    budget.bytes-=out.data.size();
    if(large || out.data.size()>cap)out.error=QtUiText("слишком большой ответ");
    else if(!timeout.isActive())out.error=QtUiText("истекло время ожидания");
    else if(reply->error()!=QNetworkReply::NoError)out.error=QtUiText("ошибка сети");
    return out;
}

// Any explicit access signal wins, including an error envelope sent with HTTP 200 or 5xx.
// Do not inspect the body of a normal post as if it were a server error message.
bool restricted(const QJsonObject &o, int depth=0) {
    if(depth>5)return true;
    static const QRegularExpression blocked(
        "privat|protect|not[ _-]?found|delet|removed|suspend|(?:tweet|post)(?: is)?[ _-]?unavailable|unauthor|forbidden|denied|"
        "log[ _-]?in|sign[ _-]?in|authenticat|restrict|locked|withheld|captcha|access[ _-]?required|"
        "no such (?:tweet|post)|gated|not[ _-]?authorized|permission|rate[ _-]?limit|not[ _-]?available|does not exist|could not find|blocked|"
        "\\b(?:401|403|404|410|429|451)\\b",QRegularExpression::CaseInsensitiveOption);
    for(auto key:{"private","is_private","protected","is_protected","deleted","requires_login","login_required","withheld","restricted","isPrivate","isProtected","isDeleted","loginRequired","requiresLogin","is_deleted","user_protected"})
        if(o.value(key).toVariant().toBool())return true;
    for(auto key:{"code","status","statusCode","status_code","http_code","error_code"}){
        int c=o.value(key).toVariant().toInt();
        if((c>=300 && c<500) || c==63 || c==144 || c==179)return true;
    }
    for(auto key:{"message","detail","reason","status","code","error","errors","title","type","errorMessage","error_message","error_description","visibility","state"}){
        const auto v=o.value(key);
        if(blocked.match(v.toString()).hasMatch())return true;
        if(v.isObject() && restricted(v.toObject(),depth+1))return true;
        for(auto e:v.toArray())
            if(blocked.match(e.toString()).hasMatch() || (e.isObject() && restricted(e.toObject(),depth+1)))return true;
    }
    for(auto key:{"author","user","tweet","data"})
        if(o.value(key).isObject() && restricted(o.value(key).toObject(),depth+1))return true;
    return false;
}
struct Failure {
    QString reason;
    bool stop=false;
};
Failure responseError(const Reply &r,const QJsonObject &root={}) {
    const auto c=r.status;
    if(c>=300 && c<500){
        if(c==404 || c==410)return {QString(QtUiText("пост или фото не найдены (HTTP %1)")).arg(c),true};
        if(c==429)return {QtUiText("лимит запросов (HTTP 429)"),true};
        if(c<400)return {QtUiText("переадресация запрещена"),true};
        return {QString(QtUiText("доступ отклонён (HTTP %1)")).arg(c),true};
    }
    if(restricted(root) || (!root["tweet"].isObject() && !root["tweetID"].isString() &&
       restricted(QJsonObject{{"message",root["text"]}})))return {QtUiText("пост закрыт, удалён или требует входа"),true};
    if(root.isEmpty() && !r.data.startsWith("\xff\xd8") && !r.data.startsWith("\x89PNG") && !r.data.startsWith("RIFF")){
        const auto head=QString::fromUtf8(r.data.left(16384));
        if(restricted(QJsonObject{{"message",head}}))
            return {QtUiText("сервис ограничил доступ или пост недоступен"),true};
    }
    if(c>=500)return {QString(QtUiText("ошибка сервиса (HTTP %1)")).arg(c)};
    if(!r.error.isEmpty())return {r.error};
    if(c!=200)return {QtUiText("неверный ответ")};
    return {};
}

bool photoUrl(const QString &url) {
    static const QRegularExpression allow(
        R"(\Ahttps://pbs\.twimg\.com/media/[A-Za-z0-9_-]{1,128}(?:\.(?:jpg|jpeg|png|webp)(?:\?name=(?:small|medium|large|orig|4096x4096))?|\?format=(?:jpg|jpeg|png|webp)(?:&name=(?:small|medium|large|orig|4096x4096))?)\z)");
    return allow.match(url).hasMatch();
}
Failure parse(const Reply &r, bool vx, const QString &id, QString &text, QStringList &urls) {
    const auto root=QJsonDocument::fromJson(r.data).object();
    auto err=responseError(r,root);
    if(!err.reason.isEmpty())return err;
    const auto tweet=vx ? root : root["tweet"].toObject();
    const auto media=tweet["media"].toObject();
    if((!vx && root["code"].toInt()!=200) || (vx && root.contains("code") && root["code"].toInt()!=200) || tweet[vx?"tweetID":"id"].toString()!=id ||
       !tweet["text"].isString() || (root.contains("error") && !root["error"].isNull() && root["error"]!=QJsonValue(false)) ||
       !root["errors"].toArray().isEmpty())return {QtUiText("неверный ответ или другой номер поста")};
    text=tweet["text"].toString().trimmed();
    if(text.size()>30000)return {QtUiText("слишком длинная подпись")};
    const auto items=vx ? tweet["media_extended"] : (media.contains("all") ? media["all"] : media["photos"]);
    if(!items.isArray() && !items.isUndefined())return {QtUiText("неверный список фото")};
    for(auto v:items.toArray()){
        auto item=v.toObject();
        const auto kind=item["type"].toString();
        if(kind=="video" || kind=="gif" || kind=="animated_gif" || kind=="mosaic_photo")continue;
        if(kind!=(vx?"image":"photo"))return {QtUiText("неизвестный тип вложения")};
        auto url=item["url"].toString();
        if(!photoUrl(url))return {QtUiText("недопустимый адрес фото")};
        const auto path=QUrl(url).path().section('.',0,0);
        for (const auto &previous:urls)
            if(QUrl(previous).path().section('.',0,0)==path)return {QtUiText("повтор фото")};
        if(urls.size()>=4)return {QtUiText("неверное число или повтор фото")};
        urls<<url;
    }
    if(urls.isEmpty())return {QtUiText("нет отдельных фотографий")};
    return {};
}

Failure download(const QStringList &urls, Budget &budget, const QString &dir, QStringList &files) {
    for(const auto &url:urls){
        auto r=request(QUrl(url,QUrl::StrictMode),12*1024*1024,budget);
        const bool json=r.data.startsWith('{') || r.data.startsWith(' ') || r.data.startsWith('\n');
        auto err=responseError(r,json?QJsonDocument::fromJson(r.data).object():QJsonObject());
        if(!err.reason.isEmpty())return {QString(QtUiText("фото %1, ")).arg(files.size()+1)+err.reason,err.stop};
        QBuffer input(&r.data);
        input.open(QIODevice::ReadOnly);
        QImageReader decoder(&input);
        const auto format=decoder.format();
        const auto size=decoder.size();
        if((format!="jpeg" && format!="png" && format!="webp") || size.isEmpty() ||
           size.width()>16000 || size.height()>16000 || qint64(size.width())*size.height()>24000000 ||
           decoder.read().isNull())return {QtUiText("повреждённое или слишком большое фото")};
        const auto suffix=format=="jpeg"?QByteArray("jpg"):format;
        const auto name=dir+QString("/X-%1.").arg(files.size()+1)+QString::fromLatin1(suffix);
        QFile file(name);
        if(!file.open(QIODevice::WriteOnly) || file.write(r.data)!=r.data.size() || !file.flush())
            return {QtUiText("не удалось записать фото"),true};
        files<<name;
    }
    return {};
}
}
Map XPost::fetch(const QString &id,const QString &root,std::function<void()> switching) {
    if(id.isEmpty() || statusId("https://x.com/i/status/"+id)!=id)return {{"error",QtUiText("Неверный номер поста X.")}};
    Budget budget;
    budget.clock.start();
    QStringList issues;
    for(bool vx:{false,true}){
        if(vx) switching();
        const QString source=vx?"vxTwitter":"FxEmbed";
        const QString base=vx?"https://api.vxtwitter.com/i/status/":"https://api.fxtwitter.com/status/";
        budget.until=qMin(22000,int(budget.clock.elapsed())+11000);
        QString text;
        QStringList urls,files;
        auto err=parse(request(QUrl(base+id),1024*1024,budget),vx,id,text,urls);
        if(err.reason.isEmpty()){
            QTemporaryDir temp(root+"/x-XXXXXX");
            if(!temp.isValid())return {{"error",QtUiText("Нет временной папки. Добавьте файлы вручную.")}};
            err=download(urls,budget,temp.path(),files);
            if(err.reason.isEmpty()){
                temp.setAutoRemove(false); // now owned by Studio's temporary parent directory
                return {{"paths",files},{"post",text},{"source",source},{"previous",issues.join(". ")}};
            }
        }
        issues<<source+" — "+err.reason;
        if(err.stop || budget.bytes<=0 || budget.clock.elapsed()>=22000)break;
    }
    return {{"error",issues.join(". ")+QtUiText(". Добавьте локальные файлы.")}};
}

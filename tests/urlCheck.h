#pragma once
#include "../src/ImportLink.h"

inline int urlCheck(QQuickWindow *w, Studio &db, bool again) {
    const int width=qEnvironmentVariableIntValue("TG_URL");
    if (width!=1366 && width!=1024) return 2;
    w->resize(width,width==1366?768:680);
    QTest::qWait(500);
    qInfo()<<"OFFLINE link routing, synthetic responses, QPainter JPEG, local Tesseract"<<w->size()
           <<(again?"restart":"import");
    auto get=[&](QString name){return lookup(w->contentItem(), name);};
    auto check=[&](bool ok,QString message){
        if(!ok) {
            qCritical()<<"FAIL"<<message<<db.notice;
            w->grabWindow().save("failure.png");
            exit(1);
        }
        qInfo().noquote()<<"PASS"<<message;
    };
    auto click=[&](QString name){
        auto it=get(name);
        if(!it || !it->isEnabled()) check(false,"missing or disabled "+name);
        auto pos=it->mapToScene(it->boundingRect().center()).toPoint();
        if(!w->contentItem()->boundingRect().contains(pos))check(false,"offscreen "+name);
        QTest::mouseClick(w,Qt::LeftButton,{},pos);
        QTest::qWait(65);
    };
    auto paste=[&](QString name,QString value){
        click(name);
        QGuiApplication::clipboard()->setText(value);
        QTest::keyClick(w,Qt::Key_A,Qt::ControlModifier);
        QTest::keyClick(w,Qt::Key_V,Qt::ControlModifier);
        QTest::qWait(80);
    };
    auto settle=[&](){
        QElapsedTimer t;t.start();
        while(!db.busy.isEmpty() && t.elapsed()<120000) QTest::qWait(25);
        if(!db.busy.isEmpty())check(false,"job timed out");
        QTest::qWait(155);
    };
    auto shot=[&](QString name){
        QTest::qWait(220);
        if(!w->grabWindow().save(name+".png"))check(false,"screenshot "+name);
    };
    auto hash=[](QString path){
        QFile f(path);
        if(!f.open(QIODevice::ReadOnly))return QByteArray();
        return QCryptographicHash::hash(f.readAll(),QCryptographicHash::Sha256);
    };
    auto assets=[&](){return db.project["assets"].toList();};
    auto texts=[&](){return db.project["texts"].toList();};
    auto slides=[&](){return db.project["importDrafts"].toList();};
    auto layers=[&](){return db.slide()["layers"].toList();};
    auto trace=[](){
        QFile f("requests.txt");
        return f.open(QIODevice::ReadOnly)?f.readAll():QByteArray();
    };
    qputenv("TG_X","fixture");
    qputenv("TG_ALBUM","fixture");
    auto direct=[](){
        QFile f("direct.log");
        return f.open(QIODevice::ReadOnly)?f.readAll():QByteArray();
    };
    auto enter=[&](){QTest::keyClick(w,Qt::Key_Return);QTest::qWait(105);settle();};
    auto kind=[&](){return get("detectedSource")->property("text").toString();};
    if(again){
        click("project0");settle();
        QFile f("state.json");
        check(f.open(QIODevice::ReadOnly) && QJsonDocument::fromJson(f.readAll())==QJsonDocument::fromVariant(db.project),
              "restart project with direct image imports and edits");
        click("exportAll");QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(180);
        db.output(QUrl::fromLocalFile(QDir::currentPath()+"/out"),true);settle();
        check(get("exportDoneCount") && get("exportDoneCount")->property("text").toString().contains("2"),"two PNG exported");
        return 0;
    }
    check(albumArt("one.jpg",0,"FOREST") && albumArt("two.jpg",1,"ЯНВАРЬ"),"two synthetic JPEGs");
    for(auto s:{"0.0.0.0","127.0.0.1","10.0.0.1","100.88.0.1","169.254.169.254","172.31.255.1",
                "192.0.2.3","192.168.1.1","198.18.0.1","198.51.100.1","203.0.113.7","224.0.0.1",
                "255.255.255.255","168.63.129.16","::1","::ffff:127.0.0.1","fe80::1","fd00::4"})
        if(ImportLink::publicIPv4(QHostAddress(s)))check(false,"special-use address accepted");
    for(auto s:{"file:///tmp/image","http://gallery.example.org/ok","https://localhost/","https://lan.local/a",
                "https://127.0.0.1/","https://0177.0.0.1/","https://0x7f000001/","https://[::1]/",
                "https://foo@my.example.org/","https://@my.example.org/","https://my.example.org:8443/image",
                "https://x.com/user","https://x.com.other.example.org/u/status/1","https://twitter.com/i/lists/1",
                "https://t.me/c/12/34","https://t.me/+secret","https://telegram.me/secret","https://t.co/path",
                "https://instagram.com/p/picture","https://api.fxtwitter.com/status/9","https://x.com./profile"})
        if(db.linkSource(s)=="image" || db.linkSource(s)=="x" || db.linkSource(s)=="telegram")check(false,"bad route "+QString(s));
    check(db.linkSource("https://X.COM/i/status/202")=="x" &&
          db.linkSource("https://twitter.com/user/status/202/photo/1?s=11")=="x" &&
          db.linkSource("https://t.me/s/TeapotGridFixture/104")=="telegram" &&
          db.linkSource("https://gallery.example.org/a?source=x.com")=="image","routing and excluded address classes");
    click("createTop");paste("titleInput","Дневник путешествий");
    paste("linkInput","https://x.com/demo/status/31");
    check(kind().contains("Twitter") && get("xBadge") && get("xWarning") && trace().isEmpty(),"automatic X detection without transmission");
    shot("Auto-X");
    enter();
    check(get("fetch")->hasActiveFocus() && trace().isEmpty(),"field Enter on X focuses explicit consent without transfer");
    enter();
    check(trace()=="https://api.fxtwitter.com/status/31\n" && db.pending.isEmpty(),"keyboard confirmation sends once and respects denial");
    paste("linkInput","https://t.me/TeapotGridFixture/104");
    check(kind()=="Telegram" && !get("xBadge") && !get("xWarning") && db.busy.isEmpty(),"automatic Telegram detection");
    enter();
    check(get("importFeedback") && db.notice.contains("пуст") && db.pending.isEmpty(),"Enter routes Telegram fixture");
    paste("linkInput","https://t.me/c/12/34");enter();
    check(direct().isEmpty() && db.pending.isEmpty(),"private Telegram link cannot fall through");
    const QString base="https://gallery.example.org/";
    paste("linkInput",base+"view?item=17&size=large#local");
    check(kind()=="Изображение" && direct().isEmpty(),"extensionless query recognized locally");
    enter();
    check(direct()=="https://gallery.example.org/view?item=17&size=large\n" && db.pending.size()==1 &&
          hash(db.pending[0].toUrl().toLocalFile())==hash("one.jpg"),"one GET on Enter, query kept, fragment dropped");
    shot("Auto-Image");
    const auto staged=db.pending;
    for(auto path:{"html","video","bad","denied","redirect","mixed","interface","self","rebind","mismatch","dimensions","large","slow"}){
        const auto n=direct().count('\n');
        paste("linkInput",base+path);click("fetch");settle();
        check(db.pending==staged && db.project.isEmpty() && get("files")->isEnabled() &&
              get("importFeedback") && direct().count('\n')==n+1 && !db.notice.isEmpty(),"rejected without queue change: "+QString(path));
    }
    for(auto path:{"png","webp"}){
        paste("linkInput",base+path);click("fetch");settle();
        check(db.pending.size()==2,"decoded "+QString(path));db.reorder(1,-1);
    }
    click("commit");settle();
    check(slides().size()==1 && texts().size()==1 && texts().first().toMap()["text"].toString().contains("FOREST") &&
          texts().first().toMap()["file"]==assets().first().toMap()["file"],"first direct image and independent OCR");
    paste("caption","На берегу озера");click("textMaterials");click("draftAdd0");QTest::qWait(620);
    auto before=db.project;
    auto edited=layers();
    check(edited.size()==2 && edited[0].toMap()["text"]=="На берегу озера","prepared manual edit and second layer");
    click("extra");paste("linkInput",base+"html");enter();
    check(db.pending.isEmpty() && db.project==before,"HTML leaves current project untouched");
    paste("linkInput",base+"second?quality=full");click("fetch");settle();
    check(db.pending.size()==1 && db.project==before && kind()=="Изображение","additional import stages separately");
    shot("Auto-Extra");click("commit");settle();
    check(slides().size()==2 && assets().size()==2 && texts().size()==2 && layers()==edited &&
          slides().first()==before["importDrafts"].toList().first() && texts()[1].toMap()["text"].toString().contains("ЯНВАРЬ") &&
          texts()[1].toMap()["file"]==assets()[1].toMap()["file"],"additional image and OCR preserve prior edits");
    click("backgroundMaterials");click("bg1");QTest::qWait(650);
    check(layers()==edited && db.slide()["image"]==assets()[1] && !db.dirty(),"new background preserves both layers and autosaves");
    QFile f("state.json");
    const auto bytes=QJsonDocument::fromVariant(db.project).toJson();
    check(f.open(QIODevice::WriteOnly) && f.write(bytes)==bytes.size() && w->close(),"close after direct import");
    return 0;
}

#pragma once
#include "../src/XPost.h"

inline int xCheck(QQuickWindow *w, Studio &db, bool again) {
    const int width=qEnvironmentVariableIntValue("TG_X");
    if (width!=1366 && width!=1024) return 2;
    w->resize(width,width==1366?768:680);
    QTest::qWait(500);
    qInfo()<<"OFFLINE synthetic X JSON, QPainter JPEG, local Tesseract"<<w->size()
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
    auto run=[&](int id){
        const auto before=trace();
        paste("linkInput",QString("https://twitter.com/Test_User/status/%1?s=20&t=discard").arg(id));
        click("fetch");settle();
        return trace().mid(before.size());
    };
    const QStringList words{"FOREST","ЯНВАРЬ","SUMMER","RIVER"};
    const QStringList keys{"C","A","D","B"};
    auto art=[&](int i){return QDir::current().absoluteFilePath("art/"+keys[i]+".jpg");};
    const auto title=QString("Четыре сезона\nСвет и тень");
    if(again){
        check(db.catalog.size()==1,"restart one project");
        click("project0");settle();
        QFile f("state.json");
        check(f.open(QIODevice::ReadOnly) && QJsonDocument::fromJson(f.readAll())==QJsonDocument::fromVariant(db.project),
              "restart project, captions, edited layers and images intact");
        return 0;
    }
    check(db.catalog.isEmpty() && QDir().mkpath("art"),"isolated project");
    for(int i=0;i<4;i++)check(albumArt(art(i),i,words[i]),"local test JPEG "+keys[i]);
    for(auto bad:{"http://x.com/user/status/1","https://x.com@other.test/u/status/32","https://x.com.other/u/status/1",
                  "https://x.com:443/u/status/3","https://x.com/user","https://x.com/user/status/0",
                  "https://x.com/user/status/123/../3","https://x.com/u/status/99999999999999999999",
                  "https://x.com/user/status/1?url=https://other.test","https://x.com/user/status/123#abc"})
        if(!XPost::statusId(bad).isEmpty())check(false,"accepted bad input");
    check(XPost::statusId("https://x.com/i/web/status/12/photo/2?s=20")=="12","link allowlist, uint64 and query handling");
    click("createTop");paste("titleInput","Четыре сезона");
    paste("linkInput","https://x.com/demo/status/11");
    QTest::keyClick(w,Qt::Key_Return);QTest::qWait(120);
    check(get("fetch")->hasActiveFocus() && get("xWarning") && !get("xWarning")->property("truncated").toBool() &&
          get("fetch")->property("text")=="Импорт из X" && trace().isEmpty(),"warning shown, no auto request on paste or Enter");
    shot("X-Badge");
    click("xBadge");check(get("xHelpClose"),"badge click opens help");shot("X-Help");
    QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(130);
    check(get("xBadge")->hasActiveFocus(),"Escape returns to help badge");
    QTest::keyClick(w,Qt::Key_Space);QTest::qWait(130);
    check(get("xHelpClose") && trace().isEmpty(),"keyboard opens help without requests");
    click("xHelpClose");
    paste("linkInput","https://x.com.bad/u/status/11");click("fetch");settle();
    check(trace().isEmpty() && get("files")->isEnabled(),"invalid URL rejected locally");
    db.files({QUrl::fromLocalFile(art(0))});
    const auto staged=db.pending;
    for(int i:{31,32,33,34,35,36,37,38,39,41,51,52,53}){
        auto calls=run(i);
        check(calls.startsWith("https://api.fxtwitter.com/status/") && !calls.contains("api.vxtwitter") &&
              !calls.contains("Test_User") && !calls.contains("discard") &&
              db.pending==staged && db.post.isEmpty() && db.project.isEmpty() && get("files")->isEnabled(),
              "access stop, no fallback, local intact case "+QString::number(i));
        if(i==31)shot("X-Stop");
    }
    for(int i:{40,42,43,44,45,46,47,48}){
        auto calls=run(i);
        check(calls.contains("api.vxtwitter.com/i/status/") && !calls.contains("invalid") &&
              !calls.contains("avatar") && db.pending==staged && db.post.isEmpty() &&
              db.project.isEmpty() && get("importFeedback")->property("text").toString().contains("vxTwitter"),
              "atomic failure, mosaic/unsafe URL, mismatched ID or incomplete image case "+QString::number(i));
        if(i==42)shot("X-Failure");
    }
    db.reorder(0,-1);
    auto mixed=run(12);
    check(mixed.count("pbs.twimg.com")==4 && !mixed.contains("invalid") && !mixed.contains("vxtwitter") &&
          db.pending.size()==4 && db.post==title,"FxEmbed mixed all array excludes mosaic and video");
    db.reset();
    auto calls=run(11);
    check(calls.count("api.fxtwitter.com")==1 && calls.count("pbs.twimg.com")==4 && !calls.contains("vxtwitter") &&
          db.pending.size()==4 && db.post==title && get("ocr")->property("checked").toBool(),"FxEmbed four separate photos and caption");
    for(int i=0;i<4;i++)check(hash(db.pending[i].toUrl().toLocalFile())==hash(art(i)),"queued "+keys[i]);
    auto last=get("discardQueued3");
    auto grid=last->parentItem();
    while(grid && !grid->clip())grid=grid->parentItem();
    check(grid && grid->boundingRect().contains(last->mapRectToItem(grid,last->boundingRect())),
          "last photo controls fully within queue at this window size");
    shot("X-Queue");
    click("commit");settle();
    check(slides().size()==4 && texts().size()==5 && texts()[0].toMap()["source"]=="X" &&
          texts()[0].toMap()["text"]==title,"independent X caption");
    for(int i=0;i<4;i++){
        auto draft=texts()[i+1].toMap(),asset=assets()[i].toMap();
        check(asset==slides()[i].toMap()["image"] && hash(db.path+asset["file"].toString())==hash(art(i)) &&
              draft["file"]==asset["file"] && draft["text"].toString().contains(words[i]) &&
              !draft["words"].toList().isEmpty(),"ordered asset and local OCR "+words[i]);
    }
    click("textMaterials");click("draftReplace0");paste("caption","Ручная правка");
    click("draftAdd1");click("backgroundMaterials");click("bg2");QTest::qWait(520);
    auto previous=db.project;auto selection=db.selected;
    check(layers().size()==2 && layers()[0].toMap()["text"]=="Ручная правка","cross-source edited composition");
    click("extra");
    for(auto id:{22,23,24}){
        auto calls=run(id);
        check(calls.count("api.vxtwitter.com")==1 && db.pending.size()==4 && db.post=="Закат над озером" &&
              db.project==previous,"fallback after malformed response, timeout or API failure "+QString::number(id));
        db.reset();
    }
    calls=run(21);
    check(calls.contains("api.fxtwitter.com/status/21\nhttps://api.vxtwitter.com/i/status/21") &&
          db.pending.size()==4 && db.post=="Закат над озером" && db.project==previous &&
          get("importFeedback")->property("text").toString().contains("vxTwitter"),"5xx switches source in additional import");
    shot("X-Fallback");
    const auto pending=db.pending;
    run(42);
    check(db.pending==pending && db.post=="Закат над озером" && db.project==previous,"failed batch preserves both queue and prior caption");
    click("commit");settle();
    check(slides().size()==8 && assets().size()==8 && texts().size()==10 && texts()[5].toMap()["source"]=="X" &&
          texts()[5].toMap()["text"]=="Закат над озером" && db.selected==selection &&
          previous["importDrafts"].toList()==slides().mid(0,4) && previous["texts"].toList()==texts().mid(0,5),
          "append retains old slides, edits, layers, selection and separate captions");
    for(int i=0;i<4;i++)check(hash(db.path+assets()[i+4].toMap()["file"].toString())==hash(art(i)) &&
          texts()[i+6].toMap()["text"].toString().contains(words[i]),"vxTwitter ordered photo and OCR "+keys[i]);
    QTest::qWait(550);
    QFile f("state.json");
    auto bytes=QJsonDocument::fromVariant(db.project).toJson();
    check(f.open(QIODevice::WriteOnly) && f.write(bytes)==bytes.size() && !db.dirty(),"autosaved");
    f.close();
    check(w->close(),"offline X complete");
    return 0;
}

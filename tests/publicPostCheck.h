#pragma once
#include "../src/ImportLink.h"

inline int publicPostCheck(QQuickWindow *win, Studio &db) {
    const auto width=qEnvironmentVariableIntValue("TG_PUBLIC_WIDTH");
    win->resize(width,width==1024?680:768);
    QTest::qWait(490);
    auto check=[&](bool ok,QString note) {
        if(!ok){qCritical().noquote()<<"FAIL"<<note<<db.notice;win->grabWindow().save("failure.png");exit(1);}
        qInfo().noquote()<<"PASS"<<note;
    };
    auto get=[&](QString n){return lookup(win->contentItem(),n);};
    auto click=[&](QString n){
        auto *o=get(n);check(o && o->isEnabled(),"control "+n);
        QTest::mouseClick(win,Qt::LeftButton,{},o->mapToScene(o->boundingRect().center()).toPoint());
        QTest::qWait(140);
    };
    auto paste=[&](QString value){
        click("linkInput");QGuiApplication::clipboard()->setText(value);
        QTest::keyClick(win,Qt::Key_A,Qt::ControlModifier);QTest::keyClick(win,Qt::Key_V,Qt::ControlModifier);
        QTest::qWait(100);
    };
    QTemporaryDir root;
    check(root.isValid(),"private fixture directory");
    const auto bluesky="https://bsky.app/profile/example.bsky.social/post/photo";
    const auto masto="https://mastodon.social/@example_user/1234";
    const auto commons="https://commons.wikimedia.org/wiki/File:Example.jpg";
    const auto sky=ImportLink::post(bluesky,root.path()), m=ImportLink::post(masto,root.path()), c=ImportLink::post(commons,root.path());
    const auto paths=sky.value("paths").toStringList();
    check(paths.size()==2 && sky["previewCount"].toInt()==1 && sky["post"]=="Blue sky fixture" &&
          QImage(paths[0]).pixelColor(0,0).red()>150 && QImage(paths[1]).pixelColor(0,0).blue()>150,
          "Bluesky public handle, caption and two ordered images; official thumbnail fallback");
    check(m["post"]=="Mastodon post" && m["paths"].toStringList().size()==1,"Mastodon keeps caption and ignores video");
    check(c["post"].toString().contains("A. Artist") && c["post"].toString().contains("CC BY 4.0")
          && c["paths"].toStringList().size()==1,"Commons retains source author and license");
    check(ImportLink::post("https://bsky.app/profile/example.bsky.social/post/video",root.path()).contains("error") &&
          ImportLink::post("https://bsky.app/profile/example.bsky.social/post/unsafe",root.path()).contains("error") &&
          ImportLink::post("https://mastodon.social/@other/1234",root.path()).contains("error") &&
          ImportLink::source("https://bsky.app/profile/example.bsky.social")=="unsupported",
          "reject video-only, unapproved image host, mismatched author and bare profile");
    click("createTop");
    paste("https://www.pinterest.com/pin/1234/");
    check(get("detectedSource")->property("text")=="Pinterest" &&
          !get("fetch") && get("files") && db.pending.isEmpty() && db.busy.isEmpty(),
          "Pinterest is detected, fallback does not request network");
    check(win->grabWindow().save("PinterestFallback.png"),"capture file fallback");
    paste("https://www.instagram.com/p/ABC/");
    check(get("detectedSource")->property("text")=="Instagram" && db.pending.isEmpty(),"Instagram is detected");
    paste(bluesky);
    check(win->grabWindow().save("BlueskyDetected.png"),"capture automatic Bluesky source detection");
    click("fetch");
    QElapsedTimer t;t.start();
    while(!db.busy.isEmpty() && t.elapsed()<10000)QTest::qWait(35);
    QTest::qWait(230);
    check(db.pending.size()==2 && get("importFeedback") &&
          get("importFeedback")->property("text").toString().contains("официальная уменьшенная копия"),"UI receives both photos and explains preview fallback");
    check(win->grabWindow().save("PublicImport.png"),"capture new project link input");
    db.commit("Проверка Bluesky",false);
    t.restart();
    while(!db.busy.isEmpty() && t.elapsed()<10000)QTest::qWait(35);
    const auto texts=db.project.value("texts").toList();
    check(db.project.value("assets").toList().size()==2 &&
          std::any_of(texts.begin(),texts.end(),[](const auto &x) {
              return x.toMap().value("source")=="Bluesky" && x.toMap().value("text")=="Blue sky fixture"
                  && x.toMap().value("author")=="@example.bsky.social";
          }), "creating saves both assets and separate attributed Bluesky caption");
    const auto assets=db.project.value("assets").toList();
    const auto source=QString::fromLatin1(bluesky);
    check(std::all_of(assets.begin(),assets.end(),[&source](const auto &a) {
        return a.toMap().value("origin").toMap().value("sourceUrl")==source;
    }),"photo origins remain attached to both imported assets");
    return 0;
}

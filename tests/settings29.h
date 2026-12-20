#pragma once
#include <QStandardPaths>
inline int settings29Check(QQuickWindow *w, Studio &) {
    const int width=qEnvironmentVariableIntValue("TG_SETTINGS29");
    w->resize(width,width==1024?680:768);
    auto wait=[] {QTest::qWait(530);};
    auto get=[&](QString id){return lookup(w->contentItem(),id);};
    auto check=[&](bool ok,QString note){
        if(!ok){qCritical().noquote()<<"FAIL"<<note;w->grabWindow().save("failure29.png");exit(1);}
        qInfo().noquote()<<"PASS"<<note;
    };
    auto rect=[&](QString id){
        auto *o=get(id); check(o,"control "+id);
        return o->mapRectToScene(o->boundingRect());
    };
    auto click=[&](QString id) {
        QTest::mouseClick(w,Qt::LeftButton,{},rect(id).center().toPoint());wait();
    };
    auto shot=[&](QString name){check(w->grabWindow().save(name+".png"),"capture "+name);};
    const auto cache=QStandardPaths::writableLocation(QStandardPaths::CacheLocation)+"/font-downloads-v1";
    QDir().mkpath(cache);
    const auto testFont=cache+"/caveat.ttf";
    check(QFile::copy(qEnvironmentVariable("TG_FONT_FIXTURE"),testFont),"known valid font in isolated cache");
    QTest::mouseMove(w,QPoint(65,w->height()/2)); wait();click("toSettings");
    QTest::mouseMove(w,QPoint(320,56));wait();
    const auto original=QList<QRectF>{rect("motionSetting"),rect("denseSetting"),rect("memoryCard")};
    const auto sameSettings=[&]{return original==QList<QRectF>{rect("motionSetting"),rect("denseSetting"),rect("memoryCard")};};
    check(get("settingsEvidenceArt")->property("status").toInt()==1 && !get("settingsMirrorArt"),"A shown on opening");
    check(rect("settingsSetPiece").left()>rect("settingsCards").right(),"decor has its own column");
    check(get("settingsCacheLevel")->height()>15 && get("clearFontCache")->isEnabled(),"gauge reflects loaded cache");
    shot("Settings29-A");
    click("settingsConceptB");
    check(!get("settingsEvidenceArt")&&get("settingsMirrorArt")&&get("settingsMirrorArt")->property("status").toInt()==1,"B switches artwork");
    check(sameSettings(),"A/B does not move or replace settings controls");
    for(int i=0;i<3;++i) {
        const auto id=QStringList{"appearanceCard","libraryCard","memoryCard"}[i];
        QTest::mouseMove(w,rect(id).topLeft().toPoint()+QPoint(36,16)); wait();
        for(int j=0;j<3;++j) {
            const auto o=get("settingsStep"+QString::number(j));
            check(o && (o->property("lit").toBool()==(i==j)),"hover lights only corresponding tread");
        }
    }
    shot("Settings29-B");
    click("settingsConceptA");
    check(get("settingsCacheLevel")->height()>15,"cached value survives decor switch");
    click("clearFontCache");
    check(!QFileInfo::exists(testFont)&&get("settingsCacheLevel")->height()<.5,"actual cache removal drains gauge");
    QTest::mouseMove(w,QPoint(300,59));wait();shot("Settings29-empty");
    w->resize(780,680);wait();
    check(rect("settingsSetPiece").top()>=rect("settingsCards").bottom(),"at narrow size decor stacks below cards");
    return 0;
}

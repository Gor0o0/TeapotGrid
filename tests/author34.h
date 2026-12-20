#pragma once
inline int author34Check(QQuickWindow *w, Studio &) {
    const auto width=qEnvironmentVariableIntValue("TG_AUTHOR34");
    w->resize(width,width==1024?680:768);
    auto wait=[] {QTest::qWait(550);};
    auto get=[&](QString id){return lookup(w->contentItem(),id);};
    auto check=[&](bool ok,QString note){
        if(!ok){qCritical().noquote()<<"FAIL"<<note;exit(1);}
        qInfo().noquote()<<"PASS"<<note;
    };
    auto click=[&](QString id){
        auto *o=get(id);
        check(o!=nullptr,"control "+id);
        QTest::mouseClick(w,Qt::LeftButton,{},o->mapToScene(o->boundingRect().center()).toPoint());
        wait();
    };
    wait();
    check(!get("authorHall"),"library has no author backdrop");
    QTest::mouseMove(w,QPoint(65,w->height()/2)); wait();click("toAuthor");
    QTest::mouseMove(w,QPoint(321,57));wait();
    auto *art=get("authorHall");
    auto *credits=get("authorCredits");
    check(art && art->property("status").toInt()==1 && art->opacity()<.4,"faint hall loaded");
    check(credits && !get("settingsHall") && !get("authorStage") && !get("authorExhibitCaption"),"only original credits over new artwork");
    check(credits->mapRectToScene(credits->boundingRect()).center().x() > art->mapRectToScene(art->boundingRect()).center().x()-1 &&
          credits->mapRectToScene(credits->boundingRect()).center().x() < art->mapRectToScene(art->boundingRect()).center().x()+1,
          "credits and vanishing point share the center");
    check(w->grabWindow().save("Author34.png"),"capture author page");
    click("backLibrary");
    check(!get("authorHall"),"back returns to library");
    QTest::mouseMove(w,QPoint(65,w->height()/2));wait();click("toSettings");
    check(get("settingsHall")&&!get("authorHall"),"settings retains distinct gallery");
    return 0;
}

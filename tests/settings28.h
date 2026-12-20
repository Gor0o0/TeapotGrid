#pragma once
inline int settings28Check(QQuickWindow *w, Studio &) {
    const int width=qEnvironmentVariableIntValue("TG_SETTINGS28");
    w->resize(width,width==1024?680:768);
    QTest::qWait(540);
    auto get=[&](QString id){return lookup(w->contentItem(),id);};
    QTest::mouseMove(w,QPoint(65,w->height()/2));QTest::qWait(570);
    const auto button=get("toSettings");
    if(!button){qCritical()<<"FAIL settings not reachable";return 1;}
    QTest::mouseClick(w,Qt::LeftButton,{},button->mapToScene(button->boundingRect().center()).toPoint());
    QTest::mouseMove(w,QPoint(35,25));QTest::qWait(690);
    const auto decor=get("settingsEvidenceArt"), cards=get("settingsCards");
    if(!cards||!get("motionSetting")||!get("denseSetting")||!get("clearFontCache")) {
        qCritical()<<"FAIL settings controls";return 1;
    }
    if(!decor || decor->property("status").toInt()!=1 ||
       decor->mapRectToScene(decor->boundingRect()).intersects(cards->mapRectToScene(cards->boundingRect()))) {
        qCritical()<<"FAIL settings art not loaded or overlapping";w->grabWindow().save("settings-failure.png");return 1;
    }
    qInfo()<<"PASS custom settings illustration loads without covering controls";
    if(!w->grabWindow().save("Settings28.png"))return 1;
    w->resize(780,680);QTest::qWait(510);
    const auto narrow=get("settingsSetPiece"), narrowCards=get("settingsCards");
    if(!narrowCards||!narrow||narrow->mapToScene({0,0}).y()<narrowCards->mapToScene({0,narrowCards->height()}).y()){
        qCritical()<<"FAIL narrow artwork fallback";return 1;
    }
    qInfo()<<"PASS art moves below settings when side room is limited";
    return 0;
}

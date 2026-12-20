#pragma once
inline int watch37Check(QQuickWindow *w, Studio &) {
    const auto width=qEnvironmentVariableIntValue("TG_WATCH37");
    w->resize(width,width==1024?680:768);
    auto get=[&](QString id){return lookup(w->contentItem(),id);};
    auto check=[&](bool ok,QString note){
        if(!ok){qCritical().noquote()<<"FAIL"<<note;exit(1);}
        qInfo().noquote()<<"PASS"<<note;
    };
    auto center=[&](QString id) {
        auto *o=get(id);
        check(o!=nullptr,"control "+id);
        return o->mapToScene(o->boundingRect().center()).toPoint();
    };
    auto click=[&](QString id){QTest::mouseClick(w,Qt::LeftButton,{},center(id));};
    auto wheel=[&]{QTest::mouseMove(w,QPoint(65,w->height()/2)); QTest::qWait(560);};
    auto open=[&]{wheel();click("toExit");QTest::mouseMove(w,QPoint(w->width()-70,55));QTest::qWait(560);};
    auto watch=[&]{return get("exitWatch");};
    QTest::qWait(520);
    wheel();click("toAuthor"); QTest::qWait(520);open();
    check(watch()!=nullptr && get("authorHall"),"watch appears without changing the page");
    const auto start=watch()->property("beat").toInt();
    QTest::qWait(1050);
    check(start!=watch()->property("beat").toInt(),"second hand ticks while idle");
    int previous=-1;
    for(int i=0;i<3;++i) {
        if(i>0) open();
        check(watch() && watch()->property("motionAllowed").toBool(),"motion-enabled watch visible");
        const auto button=center("stayInApp");
        QTest::mouseMove(w,button);
        QTest::mouseClick(w,Qt::LeftButton,{},button);
        QTest::qWait(33);
        check(get("exitPrompt") && watch()->property("crownPress").toDouble()>.3 &&
              qAbs(watch()->property("sweep").toDouble())<.2,"crown moves before the hand and before the action");
        auto style=watch()->property("gestureStyle").toInt();
        check(style>=0 && style!=previous,"consecutive gestures use different styles");
        previous=style;
        QTest::qWait(90);
        check(get("exitPrompt") && watch()->property("sweep").toDouble()<-10,"Stay winds the hand backward before dismissing");
        QTest::qWait(490);
        check(!get("exitPrompt") && get("authorHall"),"Stay acts only after the gesture");
    }
    open();
    if(qEnvironmentVariableIsSet("TG_RECORD37")) {
        int n=0;
        auto frame=[&] {
            auto shot=w->grabWindow();
            const auto crop=QRect((shot.width()-560)/2,(shot.height()-330)/2,560,330);
            shot.copy(crop).save(QString("f%1.png").arg(n++,3,10,QChar('0')));
        };
        auto segment=[&](int count,int step){
            QElapsedTimer time;time.start();
            for(int i=0;i<count && w->isVisible();++i) {
                const auto delay=i*step-time.elapsed();
                if(delay>0)QTest::qWait(static_cast<int>(delay));
                if(w->isVisible())frame();
            }
        };
        segment(26,42);
        click("stayInApp");
        segment(50,12);
        open();
        segment(14,42);
        QTest::mouseMove(w,center("confirmPage"));
        click("confirmPage");
        for (int i=0;i<45 && w->isVisible();++i) {
            frame();
            QTest::qWait(10);
        }
        QTest::qWait(580);
        check(!w->isVisible(),"recorded Exit closes the app");
        return 0;
    }
    if(width==1024) {
        QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(360);
        wheel();click("toSettings");QTest::qWait(520);
        click("motionSetting");QTest::qWait(250);
        open();
        check(watch()&&!watch()->property("motionAllowed").toBool()&&!watch()->property("winding").toBool(),"watch respects disabled animations");
        click("stayInApp");
        check(!get("exitPrompt"),"reduced motion performs action immediately");
        wheel();click("toExit");QTest::qWait(180);click("confirmPage");
        check(!w->isVisible(),"reduced-motion Exit closes immediately");
        return 0;
    }
    click("confirmPage");
    QTest::qWait(135);
    check(w->isVisible() && watch() && watch()->property("sweep").toDouble()>10,"Exit winds the hand forward before closing");
    QTest::qWait(470);
    check(!w->isVisible(),"Exit closes only after the gesture");
    return 0;
}

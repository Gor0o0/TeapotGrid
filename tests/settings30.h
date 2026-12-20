#pragma once
inline int settings30Check(QQuickWindow *w, Studio &) {
    int width=qEnvironmentVariableIntValue("TG_SETTINGS30");
    if(!width)width=qEnvironmentVariableIntValue("TG_SETTINGS29");
    if(!width)width=qEnvironmentVariableIntValue("TG_SETTINGS28");
    w->resize(width,width==1024?680:768);
    auto wait=[] {QTest::qWait(510);};
    auto get=[&](QString id){return lookup(w->contentItem(),id);};
    auto check=[&](bool ok,QString note){
        if(!ok){qCritical().noquote()<<"FAIL"<<note;w->grabWindow().save("failure30.png");exit(1);}
        qInfo().noquote()<<"PASS"<<note;
    };
    auto rect=[&](QString id){
        auto *o=get(id);
        check(o!=nullptr,"control "+id);
        return o->mapRectToScene(o->boundingRect());
    };
    auto click=[&](QString id){QTest::mouseClick(w,Qt::LeftButton,{},rect(id).center().toPoint());wait();};
    wait();
    check(!get("settingsHall"),"room not shown on library");
    QTest::mouseMove(w,QPoint(65,w->height()/2)); wait();click("toSettings");
    QTest::mouseMove(w,QPoint(317,57));wait();
    auto *backdrop=get("settingsHallBackground");
    check(backdrop && backdrop->property("status").toInt()==1 && backdrop->width()>=w->width()*.76 &&
          backdrop->height()>=w->height()*.84,"illustrated room covers settings sheet");
    check(get("settingsMirrorArt") && get("settingsMirrorArt")->property("status").toInt()==1,"door included in room");
    const auto backdropAlpha=backdrop->opacity(), doorAlpha=get("settingsHallDoor")->opacity();
    check(backdropAlpha>.12 && backdropAlpha<.30 && doorAlpha>backdropAlpha &&
          doorAlpha-backdropAlpha<.17,"door only slightly stronger than pale room");
    check(!get("settingsConceptA")&&!get("settingsConceptB")&&!get("settingsEvidenceArt"),"chosen theme replaces comparison");
    for(int i=0;i<3;++i) {
        const auto id=QStringList{"appearanceCard","libraryCard","memoryCard"}[i];
        QTest::mouseMove(w,rect(id).topLeft().toPoint()+QPoint(36,16)); wait();
        for(int j=0;j<3;++j) {
            const auto o=get("settingsStep"+QString::number(j));
            check(o && (o->property("lit").toBool()==(i==j)),"hover lights the corresponding tread");
        }
    }
    check(rect("settingsShelf").contains(rect("backLibrary")),
          "back button remains inside the room at standard window sizes");
    check(w->grabWindow().save("LookingGlass30.png"),"capture fullscreen settings");
    auto *toggle=get("denseSetting");
    const auto dense=toggle->property("checked").toBool();
    click("denseSetting");
    check(toggle->property("checked").toBool()!=dense,"illustration does not intercept settings clicks");
    click("denseSetting");
    const auto animation=get("motionSetting")->property("checked").toBool();
    click("motionSetting");
    check(get("motionSetting")->property("checked").toBool()!=animation,"motion control remains functional");
    click("motionSetting");
    w->resize(780,680);wait();
    check(get("settingsHallBackground") && get("memoryCard"),"room and settings remain at minimum size");
    return 0;
}

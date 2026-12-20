#pragma once

inline int explicitSlidesCheck(QQuickWindow *window, Studio &db, bool again) {
    auto wait=[] { QTest::qWait(220); };
    auto check=[&](bool ok, const QString &label) {
        if (!ok) {
            qCritical().noquote()<<"FAIL"<<label<<db.notice;
            window->grabWindow().save("slide-failure.png");
            exit(1);
        }
        qInfo().noquote()<<"PASS"<<label;
    };
    auto click=[&](const QString &name) {
        auto *button=lookup(window->contentItem(),name);
        check(button && button->isEnabled(),"control "+name);
        QTest::mouseClick(window,Qt::LeftButton,{},button->mapToScene(button->boundingRect().center()).toPoint());
        wait();
    };
    auto waitJob=[&] {
        QElapsedTimer clock;
        clock.start();
        while (!db.busy.isEmpty() && clock.elapsed()<12000) QTest::qWait(30);
        check(db.busy.isEmpty(),"job completed");
        wait();
    };
    auto saved=[&]{ return db.project.value("slides").toList(); };
    auto caption=[](const Map &s) { return s.value("layers").toList().value(0).toMap().value("text").toString(); };
    window->resize(1024,680);
    wait();
    if (again) {
        check(!db.catalog.isEmpty(),"catalog includes saved project");
        auto match=std::find_if(db.catalog.begin(),db.catalog.end(),[](const auto &v){
            return v.toMap().value("name").toString()=="Explicit slides";
        });
        check(match!=db.catalog.end(),"explicit-slide project visible in Library");
        db.open(match->toMap()["id"].toString());
        db.choose(1);
        check(caption(db.slide())=="Kept for later" && db.slideDirty(),"working revision recovered across restart");
        check(caption(saved()[1].toMap())=="A · revised","saved snapshot not modified by restoring working revision");
        return 0;
    }
    const auto base=QDir::currentPath();
    for (auto color : {QStringLiteral("red"),QStringLiteral("blue")}) {
        QImage photo(320,400,QImage::Format_RGB32);
        photo.fill(QColor(color));
        check(photo.save(base+"/"+color+".png"),"source saved "+color);
        db.files({QUrl::fromLocalFile(base+"/"+color+".png")});
    }
    const auto legacyDir=db.root+"legacy-slide/";
    QDir().mkpath(legacyDir);
    const QString key="0123456789abcdef0123456789abcdef.png";
    auto old=Project::make("Legacy slide");
    Map oldAsset{{"w",320},{"h",400},{"file",key}};
    auto oldSlide=Project::slide(oldAsset);
    oldSlide["layers"]=List{Project::layer("Older layout")};
    old["slides"]=List{oldSlide};
    check(QFile::copy(base+"/red.png",legacyDir+key) &&
          QFile::copy(base+"/red.png",legacyDir+key+".1280.png") &&
          QFile::copy(base+"/red.png",legacyDir+key+".256.png"),"legacy fixture image and previews");
    QFile oldJson(legacyDir+"project.json");
    check(oldJson.open(QIODevice::WriteOnly) &&
          oldJson.write(QJsonDocument::fromVariant(old).toJson())>0,"legacy fixture project");
    oldJson.close();
    db.open("legacy-slide"); wait();
    check(saved().size()==1 && caption(db.slide())=="Older layout" &&
          !saved().first().toMap().value("slideId").toString().isEmpty(),
          "legacy 0.10.20 composition retained and assigned internal identity");
    db.apply({{"text","Next revision"}});
    db.home();
    db.open("legacy-slide");
    check(caption(db.slide())=="Next revision" && caption(saved().first().toMap())=="Older layout",
          "legacy migrated without overwriting existing snapshot");
    db.home();
    db.commit("Explicit slides",false);
    waitJob();
    check(saved().isEmpty() && db.project["current"].toInt()==-1 && !db.slide().isEmpty(),"import begins in draft without slides");
    auto *emptyExport=lookup(window->contentItem(),"exportAll");
    check(emptyExport && !emptyExport->isEnabled(),"export disabled with zero saved slides");
    const auto cover=db.project.value("draft").toMap().value("image").toMap();
    check(cover.value("name")=="red.png","first material represented by draft");
    db.apply({{"text","A"}});
    click("saveNewSlide");
    check(saved().size()==1 && caption(saved().first().toMap())=="A","save-as-new makes first immutable snapshot");
    db.apply({{"text","A · revised"}});
    check(caption(saved().first().toMap())=="A" && db.slideDirty(),"working revision independent from export snapshot");
    click("openUnsavedSlide");
    check(caption(db.slide())=="A" && db.project["current"].toInt()==-1,"standalone draft preserved during navigation");
    click("slide0");
    check(caption(db.slide())=="A · revised" && db.slideDirty(),"returning to slide restores working revision");
    click("overwriteSlide");
    check(saved().size()==1 && caption(saved().first().toMap())=="A · revised" && !db.slideDirty(),"overwrite updates without appending");
    db.apply({{"text","B"}});
    db.changeBg(1);
    click("saveNewSlide");
    check(saved().size()==2 && caption(saved().last().toMap())=="B" && caption(saved().first().toMap())=="A · revised",
          "save-as-new appends without overwriting previously selected slide");
    db.choose(0);
    check(caption(db.slide())=="A · revised" && !db.slideDirty(),"opening original after save-as-new restores its saved composition");
    db.apply({{"text","Kept for later"}});
    db.reorderSlide(1,0);
    check(db.project["current"].toInt()==1 && db.slideDirty() && caption(db.slide())=="Kept for later" &&
          caption(saved().first().toMap())=="B","reorder retains current slide and independent working revision");
    auto dir=base+"/published";
    QDir().mkpath(dir);
    db.output(QUrl::fromLocalFile(dir),true);
    waitJob();
    const auto paths=QDir(dir).entryList(QDir::Dirs|QDir::NoDotAndDotDot);
    check(paths.size()==1,"export produced output folder");
    QImage first(dir+"/"+paths.first()+"/001.png");
    QImage last(dir+"/"+paths.first()+"/002.png");
    check(!first.isNull() && !last.isNull() && first.pixelColor(4,4)==QColor("blue") &&
          last.pixelColor(4,4)==QColor("red"),"PNG export follows saved slide ordering");
    check(last==Project::render(QImage(db.path+cover.value("file").toString()),saved().last().toMap())
                    .convertToFormat(last.format()),"PNG excludes unpublished edits");
    check(db.flush(),"working revisions flushed");
    click("closeExportDone");
    QTest::qWait(2900);
    window->grabWindow().save("explicit-slides.png");
    return 0;
}

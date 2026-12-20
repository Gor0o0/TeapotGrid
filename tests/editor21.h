#pragma once

inline int editor21Check(QQuickWindow *w, Studio &db, bool again) {
    auto wait=[] { QTest::qWait(235); };
    auto get=[&](QString name){ return lookup(w->contentItem(),name); };
    auto check=[&](bool ok, const QString &label) {
        if (!ok) {
            qCritical().noquote()<<"FAIL"<<label<<db.notice;
            w->grabWindow().save("editor21-failure.png");
            exit(1);
        }
        qInfo().noquote()<<"PASS"<<label;
    };
    auto point=[&](QString name) {
        auto *it=get(name);
        check(it && it->isEnabled(),"control "+name);
        if (auto *inspector=get("textInspector")) {
            for (auto *parent=it->parentItem();parent;parent=parent->parentItem()) {
                if (parent!=inspector) continue;
                auto rel=it->mapToItem(inspector,it->boundingRect().center());
                if (rel.y()<16 || rel.y()>inspector->height()-16) {
                    const auto y=qBound(0.,inspector->property("contentY").toDouble()+rel.y()-inspector->height()*.65,
                                       qMax(0.,inspector->property("contentHeight").toDouble()-inspector->height()));
                    inspector->setProperty("contentY",y);
                    wait();
                }
                break;
            }
        }
        return it->mapToScene(it->boundingRect().center()).toPoint();
    };
    auto click=[&](QString name){ QTest::mouseClick(w,Qt::LeftButton,{},point(name)); wait(); };
    auto key=[&](Qt::Key code, Qt::KeyboardModifiers mods=Qt::NoModifier){ QTest::keyClick(w,code,mods); wait(); };
    auto paste=[&](QString name, QString value){
        click(name);
        QGuiApplication::clipboard()->setText(value);
        key(Qt::Key_A,Qt::ControlModifier);
        key(Qt::Key_V,Qt::ControlModifier);
    };
    auto grab=[&](QString name){ check(w->grabWindow().save(name+".png"),"capture "+name); };
    auto layer=[&]{ return db.slide().value("layers").toList().value(db.selected).toMap(); };
    auto widthValue=[&]{ return layer()["width"].toDouble(); };
    auto mode=[&](const char *name){ return get("workspace")->property(name).toInt(); };
    auto box=[&](QString name) {
        auto *item=get(name);
        check(item!=nullptr,"visible geometry "+name);
        return item->mapRectToScene(item->boundingRect());
    };
    auto gripsDetached=[&] {
        check(box("gripMark0").left() - box("materialsPane").right() >= 6,"left handle separated");
        check(box("toolsPane").left() - box("gripMark1").right() >= 6,"right handle separated");
        check(box("storyboard").top() - box("gripMark2").bottom() >= 6,"bottom handle separated");
        check(box("viewIn").bottom() <= box("bottomSwitch").top(),"bottom handle does not intercept zoom controls");
    };
    const int width=qEnvironmentVariableIntValue("TG_EDITOR21");
    w->resize(width,width==1024 ? 680 : 768);
    wait();
    if(again) {
        check(!db.catalog.isEmpty(),"saved project available");
        db.open(db.catalog.first().toMap()["id"].toString()); wait();
        check(get("workspace")->property("swatches").toList().value(0).toString()=="#5a1438","pinned color persists after restart");
        return 0;
    }
    const auto source=qEnvironmentVariable("TG_EDITOR21_PHOTO");
    check(QFileInfo::exists(source),"real photo fixture");
    db.files({QUrl::fromLocalFile(source)});
    db.commit("Редактор · распознавание текста",true,true);
    QElapsedTimer job; job.start();
    while (!db.busy.isEmpty() && job.elapsed()<35000) QTest::qWait(35);
    wait();
    check(db.busy.isEmpty() && !!get("page"),"opened draft in actual Qt editor");
    check(layer().value("text")=="time to lock in" && db.slide().value("layers").toList().size()==1,
          "actual app creates one correct layer for user photo");
    check(get("caption") && get("caption")->property("text")=="time to lock in","recognized layer available in text editor");
    if (get("saveNewSlide")) click("saveNewSlide");
    QTest::mouseMove(w,QPoint(615,60)); QTest::qWait(430);
    auto *heading=get("editorProjectTitle");
    check(heading && qvariant_cast<QFont>(heading->property("font")).pixelSize()==(width<1120 ? 15 : 17),
          "compact project title size");
    gripsDetached();
    for(const auto *name : {"leftSwitch","rightSwitch","bottomSwitch"}) {
        QTest::mouseMove(w,point(name)); wait();
        gripsDetached();
    }
    QTest::mouseMove(w,QPoint(615,60)); wait();
    grab("editor21-normal");
    for (const auto &pair : {std::pair<const char *,const char *>("leftSwitch","leftMode"),{"rightSwitch","rightMode"},{"bottomSwitch","bottomMode"}}) {
        check(mode(pair.second)==2,"initial full panel");
        click(pair.first); check(mode(pair.second)==1,"full → compact");
        click(pair.first); check(mode(pair.second)==0 && !!get(pair.first),"compact → hidden with grip");
        click(pair.first); check(mode(pair.second)==2,"hidden → full");
    }
    click("leftSwitch"); click("rightSwitch"); click("bottomSwitch");
    check(get("materialsPane")->width()<150 && get("toolsPane")->width()<175 && get("storyboard")->height()<65,"three compact panels have lesser geometry");
    gripsDetached();
    grab("editor21-compact");
    key(Qt::Key_F9);
    check(!get("leftSwitch")&&!get("rightSwitch")&&!get("bottomSwitch")&&!get("storyboard")&&!get("toolsPane")&&!get("materialsPane"),"F9 hides all panels and grips");
    grab("editor21-stealth");
    key(Qt::Key_F9);
    check(mode("leftMode")==1 && mode("rightMode")==1 && mode("bottomMode")==1,"F9 restores previous modes");
    for(const auto *name : {"leftSwitch","rightSwitch","bottomSwitch"}) { click(name); click(name); }

    click("openPalette"); paste("paletteHex","#3a637f");
    click("paletteApply");
    check(layer().value("color").toString()=="#3a637f","free HEX color applies");
    click("openPalette");
    click("paletteSlot0"); paste("paletteHex","#5a1438"); click("pinPalette");
    QTest::mouseMove(w,QPoint(615,60)); wait();
    grab("editor21-palette");
    click("paletteApply");
    check(layer().value("color").toString()=="#5a1438","pinned RGB palette applies");
    paste("layerWidthNumber","61"); key(Qt::Key_Return);
    check(qAbs(widthValue()-.61)<.001,"typed numeric width applies");
    auto start=point("layerWidthNumber");
    QTest::mousePress(w,Qt::LeftButton,{},start);
    QTest::mouseMove(w,start+QPoint(16,0),30);
    QTest::mouseMove(w,start+QPoint(40,0),30);
    QTest::mouseRelease(w,Qt::LeftButton,{},start+QPoint(40,0));
    wait();
    check(widthValue()>.61,"width scrub updates text");
    click("rewriteText");
    paste("rewriteDraft","Focus, one step at a time.");
    check(layer().value("text")=="time to lock in","rewrite stays separate until apply");
    click("rewriteApply");
    check(layer().value("text")=="Focus, one step at a time.","offline rewrite draft applies explicitly");
    check(db.flush(),"project data persists");
    return 0;
}

#pragma once

inline int compact24Check(QQuickWindow *w, Studio &db) {
    auto wait=[] { QTest::qWait(190); };
    auto get=[&](QString name){ return lookup(w->contentItem(),name); };
    auto check=[&](bool ok, const QString &label) {
        if (!ok) {
            qCritical().noquote()<<"FAIL"<<label<<db.notice;
            w->grabWindow().save("compact24-failure.png");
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
    const int width=qEnvironmentVariableIntValue("TG_COMPACT24");
    w->resize(width,width==1024 ? 680 : 768);
    wait();
    const auto base=QDir::current().absoluteFilePath("art/");
    samples(base);
    QList<QUrl> urls;
    for(int i=0;i<4;++i)
        urls<<QUrl::fromLocalFile(base+QString::number(i)+QStringList{".png",".jpg",".webp"}[i%3]);
    db.files(urls);
    db.commit("Горный чай · сезонная карусель",false);
    QElapsedTimer timer;timer.start();
    while (!db.busy.isEmpty() && timer.elapsed()<25000) QTest::qWait(40);
    wait();
    check(db.busy.isEmpty() && get("toolsPane"),"editor loaded");
    for(int i=0;i<3;++i) {
        db.changeBg(i);
        db.apply({{"text",QStringList{"Горный чай","Мята","Бергамот"}[i]},
                  {"serif",true},{"bold",true},{"size",88},{"y",.21}});
        wait(); click("saveNewSlide");
    }
    click("slide1");
    point("fontPickerButton");click("fontPickerButton");
    QTest::mouseMove(w,QPoint(350,50)); wait();grab("FullClean26");key(Qt::Key_Escape);
    click("rightSwitch");
    check(mode("rightMode")==1 && get("compactFont") && !get("fontPickerButton"),"single compact inspector");
    check(box("textInspector").contains(box("placementMenuKey")) && box("textInspector").contains(box("layerMenuKey")),"controls visible without scrolling");
    auto shot=[&](QString name){QTest::mouseMove(w,QPoint(350,50)); QTest::qWait(520);grab(name);};
    shot("Compact");
    click("layerMenuKey");shot("Layers");
    const auto frame=db.layerFrame(db.selected),pageBox=box("page");
    const QRectF ink(pageBox.left()+frame.x()*pageBox.width(),pageBox.top()+frame.y()*pageBox.height(),
                     frame.width()*pageBox.width(),frame.height()*pageBox.height());
    check(w->contentItem()->boundingRect().contains(box("bulkLayerCommands")),"layer actions fit next to the inspector");
    key(Qt::Key_Escape);check(!get("bulkLayerCommands") && get("layerMenuKey")->hasActiveFocus(),"Escape returns focus");
    auto verifyMenu=[&](QString trigger,QString shotName){
        point(trigger);
        const auto b=box(trigger);
        auto bounds=[&](QPoint anchor) {
            auto r=box("fontSurface");
            check(QRectF(0,0,w->width(),w->height()).contains(r),"font list fits");
            qInfo()<<"press"<<anchor<<"popup"<<r;
            auto axis=[](double a,double extent,double limit) {
                return a+extent<=limit-6 ? a : a-extent;
            };
            check(qAbs(r.x()-axis(anchor.x(),r.width(),w->width()))<2 &&
                  qAbs(r.y()-axis(anchor.y(),r.height(),w->height()))<2,"exact anchor and edge flip");
        };
        for(auto p:{b.topLeft().toPoint()+QPoint(9,7),b.bottomRight().toPoint()-QPoint(10,7)}){
            QTest::mouseClick(w,Qt::LeftButton,{},p);wait();bounds(p);
            key(Qt::Key_Escape);
            check(!get("fontSurface") && get(trigger)->hasActiveFocus(),"escape restores trigger");
        }
        key(Qt::Key_Space);
        bounds(QPointF(b.center().x(),b.bottom()).toPoint());
        key(Qt::Key_Down);
        check(get("chooseFont-builtin-sans")->hasActiveFocus(),"arrow navigation starts at the first result");
        QTest::mouseClick(w,Qt::LeftButton,{},QPoint(320,100));wait();
        check(!get("fontSurface"),"outside closes");
        click(trigger);shot(shotName);key(Qt::Key_Escape);
    };
    verifyMenu("compactFont","CompactFonts26");
    click("compactFont");
    check(get("chooseFont-builtin-sans") && get("chooseFont-builtin-serif"),"normal font catalog opens");
    shot("Fonts");
    click("chooseFont-builtin-sans");check(!layer()["serif"].toBool(),"font applied");
    click("compactFont");click("chooseFont-builtin-serif");check(layer()["serif"].toBool(),"serif restored");
    click("compactItalic");check(layer()["italic"].toBool(),"italic applied");click("compactItalic");
    click("compactBold");check(!layer()["bold"].toBool(),"bold disabled");click("compactBold");
    const int align=layer()["align"].toInt();
    click("compactAlign");check(layer()["align"].toInt()==(align+1)%3,"alignment changed");
    click("compactAlign");click("compactAlign");
    click("compactPalette");paste("paletteHex","#7c2043");click("paletteApply");
    check(layer()["color"]=="#7c2043","palette applies");
    click("placementMenuKey");
    check(get("compactPlacementCommands") && w->contentItem()->boundingRect().contains(box("compactPlacementCommands")),"placement flyout fits");
    check(qAbs(box("placementMenuKey").center().y()-box("compactPlacementCommands").center().y())<58,"popup next to parameters trigger");
    shot("Placement");
    paste("layerWidthNumber","68");key(Qt::Key_Return);
    check(qAbs(widthValue()-.68)<.001,"width input");
    auto start=point("layerWidthNumber");
    QTest::mousePress(w,Qt::LeftButton,{},start);
    QTest::mouseMove(w,start+QPoint(14,0),30);
    QTest::mouseMove(w,start+QPoint(30,0),30);
    QTest::mouseRelease(w,Qt::LeftButton,{},start+QPoint(30,0));wait();
    check(widthValue()>.68,"width drag");
    click("fontSizeSlider");check(layer()["size"].toInt()!=88,"size changed");
    click("placeCenter");check(qAbs(layer()["y"].toDouble()-.5)<.001,"centered");
    key(Qt::Key_Escape);check(!get("compactPlacementCommands"),"escape closes flyout");
    auto currentLayerMenu=[&]{ click("layerMenu"+QString::number(db.selected)); };
    currentLayerMenu();
    check(get("compactLayerCommands") && w->contentItem()->boundingRect().contains(box("compactLayerCommands")),"layer flyout fits");
    click("layerDuplicate");
    check(db.slide()["layers"].toList().size()==2,"duplicate");
    currentLayerMenu();click("layerHide");check(layer()["hidden"].toBool(),"hidden");
    currentLayerMenu();click("layerHide");currentLayerMenu();click("copyLayers");check(db.canPaste(),"copied");
    check(!get("compactLayerCommands"),"transfer closes layer commands");
    click("layerMenuKey");check(get("pasteLayers") && get("pasteLayers")->isEnabled(),"paste available on reopen");
    QTest::mouseClick(w,Qt::LeftButton,{},QPoint(450,110));wait();
    check(!get("bulkLayerCommands"),"outside closes flyout");
    check(get("layerRow0") && get("layerRow1") && get("layerEye0"),"compact inspector keeps real rows instead of a selector");
    click("compactRewrite");paste("rewriteDraft","Зелёный чай");click("rewriteApply");
    check(layer()["text"]=="Зелёный чай","rewrite");
    currentLayerMenu();click("compactSaveText");
    check(!get("compactLayerCommands") && !db.project["texts"].toList().isEmpty(),"save text preset");
    click("caption");key(Qt::Key_F9);check(!get("toolsPane"),"stealth hides rail");
    key(Qt::Key_F9);check(get("compactFont") && mode("rightMode")==1,"restore compact rail");
    click("rightSwitch");check(!get("toolsPane"),"hide inspector");
    click("rightSwitch");check(get("fontPickerButton") && !get("compactFont"),"full inspector");
    verifyMenu("fontPickerButton","FullFonts26");
    click("fontPickerButton");click("chooseFont-builtin-sans");
    check(!layer()["serif"].toBool(),"full picker works");
    paste("layerWidthNumber","61");key(Qt::Key_Return);
    check(qAbs(widthValue()-.61)<.001,"full placement control");
    check(db.project["slides"].toList().size()==3 && db.flush(),"saved revisions preserved");
    return 0;
}

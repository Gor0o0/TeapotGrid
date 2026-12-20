#pragma once

inline int layers27Check(QQuickWindow *w, Studio &db) {
    const int width=qEnvironmentVariableIntValue("TG_LAYERS27");
    w->resize(width,width==1024?680:768);
    auto wait=[] {QTest::qWait(210);};
    auto get=[&](QString id){return lookup(w->contentItem(),id);};
    auto check=[&](bool ok,QString note){
        if(!ok){qCritical().noquote()<<"FAIL"<<note<<db.notice;w->grabWindow().save("failure27.png");exit(1);}
        qInfo().noquote()<<"PASS"<<note;
    };
    auto center=[&](QString id){
        const auto *obj=get(id);
        check(obj&&obj->isEnabled(),"control "+id);
        return obj->mapToScene(obj->boundingRect().center()).toPoint();
    };
    auto click=[&](QString id,Qt::KeyboardModifiers m=Qt::NoModifier){
        QTest::mouseClick(w,Qt::LeftButton,m,center(id));wait();
    };
    auto shot=[&](QString name){
        QTest::mouseMove(w,QPoint(349,42));wait();
        check(w->grabWindow().save(name+".png"),"capture "+name);
    };
    auto key=[&](Qt::Key k,Qt::KeyboardModifiers m=Qt::NoModifier){QTest::keyClick(w,k,m);wait();};
    auto texts=[&](){
        QStringList list;
        for(const auto &v:db.slide()["layers"].toList())list<<v.toMap()["text"].toString();
        return list;
    };
    auto logical=[&]{return db.slide()["layers"].toList().value(db.selected).toMap()["text"].toString();};
    auto drag=[&](int from,int to){
        const auto a=center("layerGrip"+QString::number(from)), b=center("layerRow"+QString::number(to));
        QTest::mousePress(w,Qt::LeftButton,{},a);
        const auto mid=QPoint(a.x(),(a.y()+b.y())/2);
        QTest::mouseMove(w,mid,55);
        QTest::mouseMove(w,QPoint(a.x(),b.y()),55);
        check(get("layerDropMarker"),"visible drop marker before release");
        QTest::mouseRelease(w,Qt::LeftButton,{},QPoint(a.x(),b.y()));wait();
    };
    const auto base=QDir::current().absoluteFilePath("art/");
    samples(base);db.files({QUrl::fromLocalFile(base+"1.jpg")});db.commit("Горный чай · этикетка",false);
    QElapsedTimer load;load.start();
    while(!db.busy.isEmpty()&&load.elapsed()<25000)QTest::qWait(35);
    wait();
    check(get("layerStack") && db.busy.isEmpty(),"editor loaded");
    const auto names=QStringList{"Весенний сбор","Мята","Горный чай"};
    const QVariantList colors{"#fff3d3","#442335","#782345"};
    for(int i=0;i<names.size();++i) {
        if(i) db.action("add");
        db.apply({{"text",names[i]},{"color",colors[i]},{"size",i==2?94:45},
                  {"y",.24+(.14*(2-i))},{"serif",true}});
    }
    wait();
    check(center("layerRow2").y()<center("layerRow0").y(),"frontmost layer displayed at top");
    check(!get("layerDuplicate")&&!get("cutLayers")&&!get("removeLayer"),"secondary controls tucked away");
    shot("Layers27-full");
    click("layerRow1");
    check(logical()=="Мята","click selects row and text");
    click("layerRow0",Qt::ShiftModifier);
    check(db.selection().size()==2,"Shift-click extends group");
    drag(2,0);
    check(texts()==QStringList{"Горный чай","Весенний сбор","Мята"} &&
          logical()=="Весенний сбор" && db.selection().size()==2,
          "drag commits order while preserving active layer and group identities");
    click("editorUndo");
    check(texts()==names && db.selection().size()==2 && logical()=="Весенний сбор","one undo restores order and selection");
    click("editorRedo");
    check(texts()==QStringList{"Горный чай","Весенний сбор","Мята"},"redo restores order");
    click("layerEye2");
    check(db.slide()["layers"].toList()[2].toMap()["hidden"].toBool() && logical()=="Весенний сбор"
          && db.layerFrame(2).isEmpty(),"eye hides exact layer without switching active layer");
    click("layerEye2");
    check(!db.slide()["layers"].toList()[2].toMap()["hidden"].toBool(),"eye shows same layer");
    click("layerRow1"); key(Qt::Key_Up,Qt::AltModifier);
    check(logical()=="Весенний сбор" && db.selected==2,"Alt arrows reorder and keep focus and selection");
    key(Qt::Key_Down);
    check(db.selected==1,"arrow selects next displayed layer");
    QTest::mouseClick(w,Qt::RightButton,{},center("layerRow1"));wait();
    check(logical()=="Мята","context menu selects the clicked row");
    check(get("layerDuplicate") && get("copyLayers") && get("removeLayer"),"overflow keeps all secondary commands");
    shot("Layers27-actions");
    key(Qt::Key_Escape);
    check(!get("layerDuplicate"),"Escape closes overflow");
    click("rightSwitch");
    check(get("workspace")->property("rightMode").toInt()==1 && get("layerStack") && !get("layerPicker"),
          "semi-hidden panel uses the same direct stack");
    db.select(2); wait();
    shot("Layers27-compact");
    const auto rail=get("layerRows");const auto area=rail->mapRectToScene(rail->boundingRect());
    check(area.contains(center("layerRow2"))&&area.contains(center("layerRow1")),"two compact rows visible");
    const auto before=texts();
    drag(2,1);
    check(texts()[1]==before[2]&&db.selected==1,"drag works in compact panel");
    key(Qt::Key_F9);
    check(!get("layerStack"),"F9 hides layer controls");
    key(Qt::Key_F9);
    check(get("layerStack"),"F9 restores layer controls");
    for(int i=0;i<6;++i) {
        db.action("add");
        db.apply({{"text", QString("Заметка %1").arg(i+1)}});
    }
    wait();
    check(texts().size()==9,"a long layer stack");
    auto *longRail=get("layerRows");
    check(longRail->property("contentHeight").toDouble()>longRail->height(),"compact stack scrolls internally");
    const auto origin=center("layerGrip8");
    const auto bottom=longRail->mapToScene(QPointF(8,longRail->height()-2)).toPoint();
    QTest::mousePress(w,Qt::LeftButton,{},origin);
    QTest::mouseMove(w,bottom,45);QTest::qWait(540);
    check(longRail->property("contentY").toDouble()>36 && get("layerDropMarker"),"holding drag at bottom auto-scrolls");
    key(Qt::Key_Escape);
    QTest::mouseRelease(w,Qt::LeftButton,{},bottom);
    wait();
    check(texts().last()=="Заметка 6","Escape cancels reorder even after auto scroll");
    db.select(8); wait();
    click("layerMenuKey");click("removeLayer");
    check(texts().size()==8&&!texts().contains("Заметка 6"),"remove works in overflow");
    click("editorUndo");
    check(texts().last()=="Заметка 6","remove is undoable");
    db.saveSlide(true); wait();
    const auto expected=texts();
    const auto id=QDir(db.path).dirName();
    check(!id.isEmpty(),"saved project identified");
    db.home();wait();db.open(id);wait();
    check(texts()==expected,"reopening retains layer order");
    return 0;
}

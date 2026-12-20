#pragma once
#include <QWheelEvent>

inline int layers28Check(QQuickWindow *w, Studio &db) {
    const int width=qEnvironmentVariableIntValue("TG_LAYERS28");
    w->resize(width,width==1024?680:768);
    auto wait=[] {QTest::qWait(250);};
    auto get=[&](QString id){return lookup(w->contentItem(),id);};
    auto check=[&](bool ok,QString note){
        if(!ok){qCritical().noquote()<<"FAIL"<<note<<db.notice;w->grabWindow().save("failure28.png");exit(1);}
        qInfo().noquote()<<"PASS"<<note;
    };
    auto rect=[&](QString id){
        const auto *obj=get(id);
        check(obj!=nullptr,"control "+id);
        return obj->mapRectToScene(obj->boundingRect());
    };
    auto click=[&](QString id,Qt::MouseButton b=Qt::LeftButton){
        QTest::mouseClick(w,b,{},rect(id).center().toPoint());wait();
    };
    auto shot=[&](QString name){
        QTest::mouseMove(w,QPoint(338,43));wait();
        check(w->grabWindow().save(name+".png"),"capture "+name);
    };
    auto key=[&](Qt::Key k){QTest::keyClick(w,k);wait();};
    auto wheel=[&](QString id,int delta){
        const auto p=rect(id).center();
        QWheelEvent e(p,w->mapToGlobal(p.toPoint()),{},QPoint(0,delta),Qt::NoButton,Qt::NoModifier,Qt::NoScrollPhase,false);
        QCoreApplication::sendEvent(w,&e);
        wait();
    };
    const auto base=QDir::current().absoluteFilePath("art/");
    samples(base);db.files({QUrl::fromLocalFile(base+"1.jpg")});db.commit("Горный чай · этикетка",false);
    QElapsedTimer load;load.start();
    while(!db.busy.isEmpty()&&load.elapsed()<25000)QTest::qWait(35);
    wait();
    check(get("layerStack") && db.busy.isEmpty(),"editor loaded");
    db.apply({{"text","Горный чай"},{"serif",true},{"bold",true},{"size",90},{"y",.22},{"color","#782345"}});
    db.saveSlide(true);wait();
    auto geometry=[&] {return QList<QRectF>{rect("layerStack"),rect("captionViewport"),rect("fontPickerButton"),rect("page")};};
    const auto full=geometry();
    auto add=[&](int i) {
        db.action("add");
        db.apply({{"text",QString("Заметка %1").arg(i)},{"hidden",true},{"size",48}});
    };
    add(1);add(2);db.select(0);wait();
    check(full==geometry(),"full layout rectangles identical with one and three layers");
    click("rightSwitch");
    auto tightGeometry=[&]{return QList<QRectF>{rect("layerStack"),rect("captionViewport"),rect("compactFont"),rect("page")};};
    const auto tight=tightGeometry();
    for(int i=3;i<50;++i) add(i);
    db.select(0);wait();
    check(tight==tightGeometry(),"compact layout rectangles identical with three and fifty layers");
    check(rect("layerRows").height()==54,"compact viewport fits exactly two rows");
    const auto mainY=get("textInspector")->property("contentY");
    auto *rail=get("layerRows");
    const double y=rail->property("contentY").toDouble();
    check(y>400,"active backmost layer is scrolled into view");
    wheel("layerRows",120);
    check(get("textInspector")->property("contentY")==mainY && rail->property("contentY").toDouble()<y,
          "wheel scrolls only layers");
    wheel("layerRows",-120);wheel("layerRows",-120);
    check(get("textInspector")->property("contentY")==mainY && tight==tightGeometry(),
          "scroll at bottom never bubbles to inspector");
    shot("Layers28-compact");
    click("expandLayers");
    check(get("expandedLayerBrowser") && rect("expandedLayerBrowser").height()>360 &&
          QRectF(0,0,w->width(),w->height()).contains(rect("expandedLayerBrowser")),
          "large manager opens fully inside window");
    check(rect("expanded-layerRows").height()==352,"expanded view fits eleven rows");
    check(tight==tightGeometry(),"opening the manager never moves editor controls");
    shot("Layers28-expanded");
    wheel("expanded-layerRows",120);
    const int from=4, to=6;
    auto a=rect("expanded-layerGrip"+QString::number(from)).center().toPoint();
    auto b=rect("expanded-layerRow"+QString::number(to)).center().toPoint();
    check(rect("expanded-layerRows").contains(a)&&rect("expanded-layerRows").contains(b),"two drag targets visible inside manager");
    QTest::mousePress(w,Qt::LeftButton,{},a);
    QTest::mouseMove(w,QPoint(a.x(),b.y()),90);
    check(get("expanded-layerDropMarker"),"manager draws insert marker");
    QTest::mouseRelease(w,Qt::LeftButton,{},QPoint(a.x(),b.y()));wait();
    check(db.slide()["layers"].toList()[6].toMap()["text"]=="Заметка 4" && db.selected==0,
          "manager reorders a different layer without switching selection");
    click("expanded-layerEye6");
    check(!db.slide()["layers"].toList()[6].toMap()["hidden"].toBool(),"manager toggles visibility");
    click("expanded-layerRow6",Qt::RightButton);
    check(get("expandedLayerBrowser")&&get("layerDuplicate"),"context menu works inside manager");
    click("layerDuplicate");
    check(db.slide()["layers"].toList().size()==51 && get("expandedLayerBrowser"),"duplicate works with manager open");
    key(Qt::Key_Escape);
    check(get("expandedLayerBrowser")&&!get("layerDuplicate"),"first Escape dismisses just layer actions");
    key(Qt::Key_Escape);
    check(!get("expandedLayerBrowser")&&get("expandLayers")->hasActiveFocus(),"second Escape closes manager, restores focus");
    check(tight==tightGeometry(),"manager edits did not move sidebar or canvas");
    click("rightSwitch");click("rightSwitch");
    check(full==geometry(),"full layout rectangles identical with one and fifty-one layers");
    shot("Layers28-full");
    return 0;
}

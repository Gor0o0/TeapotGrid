#pragma once
#include <QWheelEvent>

inline int ribbon23Check(QQuickWindow *w, Studio &db) {
    const int width=qEnvironmentVariableIntValue("TG_RIBBON23");
    w->resize(width,width==1024 ? 680 : 768);
    auto wait=[] { QTest::qWait(255); };
    auto get=[&](QString name){ return lookup(w->contentItem(),name); };
    auto check=[&](bool ok,const QString &label) {
        if (!ok) {
            qCritical().noquote()<<"FAIL"<<label<<db.notice;
            w->grabWindow().save("ribbon-failure.png");
            exit(1);
        }
        qInfo().noquote()<<"PASS"<<label;
    };
    auto box=[&](QString name){
        auto *item=get(name);
        if (!item) { check(false,"missing "+name); return QRectF{}; }
        return item->mapRectToScene(item->boundingRect());
    };
    auto click=[&](QString name){
        auto *item=get(name);
        check(item && item->isEnabled(),"control "+name);
        QTest::mouseClick(w,Qt::LeftButton,{},box(name).center().toPoint()); wait();
    };
    auto grab=[&](QString label){
        QTest::mouseMove(w,QPoint(600,60)); QTest::qWait(580);
        check(w->grabWindow().save(label+".png"),"capture "+label);
    };
    const auto base=QDir::current().absoluteFilePath("art/");
    samples(base);
    QList<QUrl> urls;
    for(int i=0;i<5;++i) {
        const auto f=base+QString::number(i)+QStringList{".png",".jpg",".webp"}[i%3];
        check(QFileInfo::exists(f),"art fixture "+QString::number(i));
        urls << QUrl::fromLocalFile(f);
    }
    db.files(urls);
    db.commit("Горный чай · сезонная карусель",false);
    QElapsedTimer job;job.start();
    while(!db.busy.isEmpty() && job.elapsed()<25000) QTest::qWait(30);
    wait();
    check(db.busy.isEmpty() && get("storyStrip"),"working editor opened");
    auto *ribbon=get("storyStrip");
    auto count=[&]{return db.project.value("slides").toList().size();};
    auto go=[&](int index){db.choose(index); wait();};
    auto structure=[&]{
        const auto lane=box("slideLane"), partition=box("slidePartition"), buttons=box("slideActions");
        check(lane.right()<partition.left() && partition.right()<buttons.left(),
              "lane, divider and fixed action block do not overlap");
        check(box("slideIndexShell").right()<lane.left() && box("saveNewSlide").right()<=w->width()-5,
              "left group is independent and save stays in window");
        check(buttons.width()<=276 && lane.width()>w->width()*.48,
              "fixed controls never take space reserved for the carousel");
    };
    structure();
    check(get("slideEmptyHint") && count()==0 && !get("slideScrollBar"),"clear empty state without horizontal scrollbar");
    auto *inspectorArt=get("inspectorTeaPattern");
    check(inspectorArt && inspectorArt->width()>210 && inspectorArt->opacity()>.4 &&
          inspectorArt->property("status").toInt()==1,"inspector SVG loads and covers a sizeable part of the panel");
    db.apply({{"text","Горный чай"},{"serif",true},{"bold",true},{"y",.22},{"size",90}});
    db.select(0);
    grab("ribbon-empty");
    click("saveNewSlide");
    check(count()==1 && !get("slideEmptyHint") && !get("slideScrollBar"),"one saved slide occupies the lane without scrolling");
    grab("ribbon-one");
    for(int i=1;i<17;++i) {
        db.changeBg(i%5);
        db.apply({{"text",QStringList{"Горный чай","Мята","Ройбуш","Бергамот","Улун"}[i%5]},
                  {"y",.22},{"serif",true},{"bold",true},{"size",84}});
        db.saveSlide(true);
    }
    go(0);
    check(count()==17 && ribbon->property("canScroll").toBool() && get("slideScrollBar"),"long carousel shows an actual draggable scrollbar");
    const auto farEdge=box("slideActions");
    const double initialX=ribbon->property("contentX").toDouble();
    auto scroll=[&](QPoint angle){
        const auto p=box("storyStrip").center();
        QWheelEvent event(p,p,QPoint(),angle,Qt::NoButton,Qt::NoModifier,Qt::NoScrollPhase,false);
        QCoreApplication::sendEvent(w,&event);
        QTest::qWait(40);
    };
    scroll({-120,0});
    check(ribbon->property("contentX").toDouble() > initialX+15,"horizontal wheel moves lane right");
    for(int i=0;i<25;++i) scroll({0,-120});
    wait();
    check(box("slideActions")==farEdge && db.project["current"].toInt()==0,"scroll never moves actions or changes selected slide");
    check(get("slide16") && box("storyStrip").contains(box("slide16").center()),"last slide reachable by scrolling");
    click("slide16");
    check(db.project["current"].toInt()==16,"last thumbnail can be selected");
    structure();
    grab("ribbon-many");
    click("bottomSwitch"); wait();
    check(get("storyboard")->height()<65 && get("saveNewSlide") && get("openUnsavedSlide"),"compact lane keeps main actions");
    structure();
    grab("ribbon-compact");
    QTest::keyClick(w,Qt::Key_F9);wait();
    check(!get("storyboard")&&!get("bottomSwitch"),"F9 hides lane and handle");
    QTest::keyClick(w,Qt::Key_F9);wait();
    check(get("storyboard")->height()<65 && get("bottomSwitch"),"F9 restores compact lane");
    return 0;
}

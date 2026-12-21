#pragma once
#include <QtTest/qtestwheel.h>
inline int floatingCaptionCheck(QQuickWindow *main, Studio &db) {
    auto wait=[](int ms=240){QTest::qWait(ms);};
    auto get=[](QQuickWindow *w,const char *id){return lookup(w->contentItem(),QString::fromLatin1(id));};
    auto expect=[&](bool ok,const char *label) {
        if (!ok) {
            qCritical().noquote()<<"FAIL"<<label;
            main->grabWindow().save("Floating-Failure.png");
            exit(1);
        }
        qInfo().noquote()<<"PASS"<<label;
    };
    auto center=[&](QQuickWindow *w,const char *name) {
        auto *item=get(w,name);
        expect(item,name);
        return item->mapToScene(item->boundingRect().center()).toPoint();
    };
    auto click=[&](QQuickWindow *w,const char *name) {
        QTest::mouseClick(w,Qt::LeftButton,{},center(w,name));wait();
    };
    auto key=[&](QQuickWindow *w,Qt::Key key,Qt::KeyboardModifiers mods=Qt::NoModifier){
        QTest::keyClick(w,key,mods); wait();
    };
    auto text=[&]{return db.slide().value("layers").toList().value(db.selected).toMap().value("text").toString();};
    auto snapshot=[&](QQuickWindow *w,const char *name){expect(w->grabWindow().save(name),"capture");};
    auto scroll=[&](QQuickWindow *w) {
        auto *view=get(w,"captionViewport");
        expect(view,"content viewport");
        auto *flick=view;
        flick->setProperty("contentY",0);
        const auto p=view->mapToScene(view->boundingRect().center());
        QTest::mouseMove(w,p.toPoint());wait(50);
        QTest::wheelEvent(w,p,QPoint(0,-120));wait(350);
        qInfo()<<"viewport geometry"<<w->geometry()<<view->size()<<p<<flick->property("contentHeight")<<flick->property("contentY");
        expect(flick->property("contentY").toReal()>0,"wheel scrolls text vertically");
        qInfo()<<"viewport metrics"<<flick->width()<<flick->property("contentWidth")<<flick->property("contentX");
        expect(qAbs(flick->property("contentX").toReal())<1.1 &&
               qAbs(flick->property("contentWidth").toReal()-view->width())<1.1,
               "content stays at viewport width without horizontal panning");
    };

    main->resize(1240,780);main->requestActivate();wait();
    QImage background(500,500,QImage::Format_RGB32);background.fill(QColor("#c48f9d"));background.save("caption-art.png");
    db.files({QUrl::fromLocalFile(QDir::current().absoluteFilePath("caption-art.png"))});
    db.commit("Чайный каталог",false);wait(430);
    const auto sample=QString("TeapotGrid · Чайная коллекция\n").repeated(5)+QString(265,'X')+
                      QString("\nСлоёный торт и горячий чай — сегодня на витрине.").repeated(14);
    db.apply({{"text",sample}}); QMetaObject::invokeMethod(get(main,"workspace"),"sync"); wait();
    auto *input=get(main,"caption");
    expect(input && input->property("text").toString()==sample,"docked field displays the active layer");
    scroll(main);
    auto *dock=get(main,"captionDock");
    auto *heading=get(main,"captionDockHeading");
    expect(dock && heading && dock->mapRectToScene(dock->boundingRect()).contains(
           heading->mapRectToScene(heading->boundingRect())),"heading and arrow share the content card");
    QTest::mouseMove(main,QPoint(600,50)); wait();
    snapshot(main,"Caption-Docked.png");
    QTest::mouseMove(main,center(main,"floatCaption")); wait(160);
    snapshot(main,"Caption-Arrow-Hover.png");
    click(main,"floatCaption");
    QQuickWindow *floating=nullptr;
    for (auto *w:QGuiApplication::allWindows())
        if (w->objectName()=="floatingCaptionWindow") floating=qobject_cast<QQuickWindow*>(w);
    expect(floating && floating->isVisible() && floating->transientParent()==main,"native floating tool window opens");
    expect(get(floating,"caption")==input && !get(main,"caption"),"same text input moves rather than duplicating");
    expect(floating->title()==QStringLiteral("Содержание слоя") || floating->title()=="Layer content","localized title");
    floating->setPosition(QPoint(450,180));floating->requestActivate();wait();
    scroll(floating);
    snapshot(floating,"Caption-Floating.png");
    auto *workspace=get(main,"workspace");
    main->requestActivate();wait();
    key(main,Qt::Key_2,Qt::ControlModifier);
    key(main,Qt::Key_2,Qt::ControlModifier);
    expect(workspace->property("rightMode").toInt()==0 && floating->isVisible(),
           "right panel can hide completely without hiding floating content");
    const auto location=floating->position()+QPoint(-130,46);
    floating->setPosition(location);wait();
    expect(floating->position()==location,"floating window can change screen position independently");
    floating->requestActivate();wait();
    click(floating,"captionViewport");
    key(floating,Qt::Key_End,Qt::ControlModifier);
    key(floating,Qt::Key_Exclam);
    expect(text()==sample+"!" && get(floating,"caption")->property("text").toString()==text(),
           "typing in floating window updates the same live layer");
    key(floating,Qt::Key_Z,Qt::ControlModifier);
    expect(text()==sample,"undo still works while the floating window has focus");
    key(floating,Qt::Key_F9);
    qInfo()<<"focus mode state"<<workspace->property("stealth")<<floating->isVisible();
    expect(workspace->property("stealth").toBool() && !floating->isVisible(),"F9 from floating window hides it");
    key(main,Qt::Key_F9);
    expect(!workspace->property("stealth").toBool() && floating->isVisible() &&
           floating->position()==location && workspace->property("rightMode").toInt()==0,
           "F9 restores floating window and position without resetting side panels");
    click(floating,"dockCaption");
    expect(!floating->isVisible() && get(main,"caption")==input &&
           workspace->property("rightMode").toInt()==2 && input->property("text").toString()==sample,
           "docking restores the same field and reopens its hidden sidebar");
    click(main,"floatCaption");
    expect(floating->isVisible(),"content can be floated again");
    floating->close();wait();
    expect(!floating->isVisible() && get(main,"caption")==input,"native close also docks without losing the text");
    return 0;
}

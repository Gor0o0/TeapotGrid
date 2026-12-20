#pragma once
inline int workspaceCheck(QQuickWindow *w, Studio &db) {
    auto get=[&](QString key){return lookup(w->contentItem(),key);};
    auto wait=[](int ms=180){QTest::qWait(ms);};
    auto center=[&](QString key){
        auto it=get(key);
        if(!it)qFatal("Missing %s",qPrintable(key));
        return it->mapToScene(it->boundingRect().center()).toPoint();
    };
    auto click=[&](QString key){QTest::mouseClick(w,Qt::LeftButton,{},center(key));wait();};
    if (db.catalog.size()!=1) qFatal("Expected a fresh copy of tests/legacy-v1");
    auto capture=[&](QString name){
        wait(200);auto page=get("page");
        qInfo()<<name<<page->mapRectToScene(page->boundingRect());
        const bool wide = w->width() == 1366;
        const bool preview = name.startsWith("Preview");
        const qreal minHeight = preview ? (wide ? 566 : 487) : (wide ? 523 : 444);
        if (page->height()+.01 < minHeight || page->width()+.01 < minHeight*.8)
            qFatal("Canvas shrank in %s",qPrintable(name));
        if(!w->grabWindow().save(name+".png"))qFatal("No image");
        std::function<void(QQuickItem*)> scan=[&](QQuickItem *item) {
            if(!item->isVisible() || item->opacity()==0)return;
            auto label=item->property("text").toString();
            if (!label.isEmpty() && item->property("truncated").toBool()) {
                if (item->parentItem() && item->parentItem()->property("down").isValid())
                    qFatal("Truncated button in %s: %s", qPrintable(name), qPrintable(label));
                qInfo()<<"elided content"<<label;
            }
            for(auto child:item->childItems())scan(child);
        };
        scan(w->contentItem());
    };
    w->resize(1366,768);wait(530);click("project0");wait(500);
    for(int size:{1366,1024}){
        w->resize(size,size==1366?768:680);wait(300);
        QTest::mouseMove(w,QPoint(size/2,15));wait();
        QString id=QString::number(size);
        capture("Text"+id);
        QTest::mouseMove(w,center("backgroundMode"));wait(100);
        if (!get("backgroundMode")->property("hovered").toBool()) return 3;
        capture("Hover"+id);
        QTest::mouseMove(w,QPoint(size/2,15));
        auto layerButton=get("layerRow0");
        if (!layerButton) return 6;
        for(int step=0; !layerButton->hasActiveFocus() && step<32; ++step) {
            QTest::keyClick(w,Qt::Key_Tab);wait(35);
        }
        if (!layerButton->hasActiveFocus() || !layerButton->property("visualFocus").toBool()) return 7;
        capture("Tab"+id);
        QTest::keyClick(w,Qt::Key_Escape);wait();
        QTest::keyClick(w,Qt::Key_F6);wait();
        if(!get("caption")->hasActiveFocus())return 4;
        capture("Focus"+id);
        QTest::keyClick(w,Qt::Key_Escape);
        click("layerHide");
        if(get("layerHide")->property("text")!="Показать")return 8;
        capture("Hidden"+id);click("layerHide");
        click("backgroundMode");capture("Photo"+id);
        click("ocrMode");capture("Area"+id);
        click("textMode");click("textMaterials");capture("Materials"+id);
        click("backgroundMaterials");click("editorPreview");capture("Preview"+id);
        QTest::keyClick(w,Qt::Key_Escape);wait();
        if(!get("caption"))return 5;
        QTest::keyClick(w,Qt::Key_Escape);wait();
    }
    // Test the styled Slider through its actual handle, then through F6.
    for (int size : {1024,1366}) {
        w->resize(size,size==1366 ? 768 : 680);wait();
        click("backgroundMode");
        const auto original = db.slide();
        auto zoom=get("zoom");
        auto knob=zoom->property("handle").value<QQuickItem*>();
        if (!knob) qFatal("Missing zoom handle");
        auto start=knob->mapToScene(knob->boundingRect().center()).toPoint();
        QTest::mousePress(w,Qt::LeftButton,{},start);
        QTest::mouseMove(w,start+QPoint(16,0),50);
        QTest::mouseMove(w,start+QPoint(40,0),50);
        QTest::mouseRelease(w,Qt::LeftButton,{},start+QPoint(40,0));wait();
        if (db.slide()["zoom"].toDouble()<=1 || db.slide()["layers"]!=original["layers"])
            qFatal("Dragging zoom failed");
        click("editorUndo");
        if (original!=db.slide()) qFatal("Zoom undo did not restore the slide");
        // Undo leaves focus on the header button. F6 goes to the canvas first.
        QTest::keyClick(w,Qt::Key_F6);wait();
        if (!get("page")->hasActiveFocus()) qFatal("Missing canvas focus after undo");
        QTest::keyClick(w,Qt::Key_F6);wait();
        if (!zoom->hasActiveFocus()) qFatal("Missing zoom focus");
        QTest::keyClick(w,Qt::Key_Right);wait();
        if (db.slide()["zoom"].toDouble()<=1) qFatal("Arrow did not zoom");
        click("editorUndo");
        if (original!=db.slide()) qFatal("Keyboard zoom undo failed");
        qInfo()<<"PASS zoom drag, F6, arrow, undo"<<size;
    }
    qInfo()<<"PASS workspace views and canvas size";
    return 0;
}

#pragma once
inline int keyboardCheck(QQuickWindow *w, Studio &db) {
    int width = qEnvironmentVariableIntValue("TG_FOCUS");
    w->resize(width, width==1024 ? 680 : 768);
    auto wait=[](int ms=90){ QTest::qWait(ms); };
    auto get=[&](QString name){ return lookup(w->contentItem(),name); };
    auto active=[&](){auto f=w->activeFocusItem();return f ? f->objectName().isEmpty()?QString(f->metaObject()->className()):f->objectName():QString("-");};
    auto layer=[&](int i){return db.slide()["layers"].toList().value(i).toMap();};
    auto report=[&](QString msg){
        auto c=get("caption");
        qInfo().noquote()<<msg<<active()<<db.selected<<layer(db.selected)["text"].toString().replace("\n","/")<<"caret"<<(c?c->property("cursorPosition").toInt():-1)<<"history"<<db.undoable()<<db.redoable();
    };
    auto check=[&](bool ok,QString name){
        if(!ok) {
            report("FAIL "+name);
            w->grabWindow().save("failure.png");
            exit(1);
        }
        qInfo().noquote()<<"PASS"<<name;
    };
    auto click=[&](QString name){
        auto it=get(name);
        if(!it) qFatal("missing %s",qPrintable(name));
        QTest::mouseClick(w, Qt::LeftButton,{},it->mapToScene(it->boundingRect().center()).toPoint());wait();
    };
    auto key=[&](Qt::Key k,Qt::KeyboardModifiers mods=Qt::NoModifier){
        QTest::keyClick(w,k,mods);wait();report(QKeySequence(int(k)|int(mods)).toString());
    };
    wait(550);
    qInfo()<<"Size"<<w->size();
    check(db.catalog.size()==1,"legacy fixture present");
    click("project0");wait(320);
    check(active()=="page" && db.project["version"]==1 && db.slide()["layers"].toList().size()==2,"opens v1 on canvas");
    const auto initial=db.slide()["layers"].toList();
    auto caption=[&](){return get("caption")->property("text").toString();};
    auto caret=[&](){return get("caption")->property("cursorPosition").toInt();};
    const QString first=layer(0)["text"].toString();
    click("page");
    check(db.selected==1 && active()=="page" && caption()==layer(1)["text"],"canvas click selects second layer");
    auto tabToLayer=[&](int layer) {
        const auto target="layerRow"+QString::number(layer);
        for (int step=0; active()!=target && step<32; ++step) key(Qt::Key_Tab);
        check(active()==target,"Tab reaches expanded layer "+QString::number(layer+1));
        key(Qt::Key_Space);
    };
    tabToLayer(0);
    check(db.selected==0 && caption()==first && active()=="layerRow0","Space selects first layer");
    key(Qt::Key_Escape);
    check(active()=="page","Escape from inspector returns to canvas");
    key(Qt::Key_F6);
    check(active()=="caption","F6 enters text inspector");
    key(Qt::Key_End,Qt::ControlModifier);
    key(Qt::Key_A);key(Qt::Key_B);
    check(caption()==first+"ab" && layer(0)["text"]==caption() && layer(1)==initial[1],"typed characters only affect chosen layer");
    key(Qt::Key_Z,Qt::ControlModifier);
    check(active()=="caption" && caption()==first && caret()==first.size() && db.redoable(),"undo preserves insertion point");
    key(Qt::Key_Z,Qt::ControlModifier|Qt::ShiftModifier);
    check(active()=="caption" && caption()==first+"ab" && caret()==first.size()+2 && !db.redoable(),"redo preserves insertion point");
    key(Qt::Key_Left);key(Qt::Key_F8);
    check(active()=="page" && !get("caption"),"preview focuses canvas");
    key(Qt::Key_Z,Qt::ControlModifier);
    check(layer(0)["text"]==first+"ab","preview blocks undo");
    key(Qt::Key_Escape);
    check(active()=="caption" && caret()==first.size()+1,"escape restores same text caret");
    key(Qt::Key_X);key(Qt::Key_Z,Qt::ControlModifier);
    check(caption()==first+"ab" && caret()==first.size()+1,"undo in middle");
    key(Qt::Key_Z,Qt::ControlModifier|Qt::ShiftModifier);
    check(caption()==first+"axb" && caret()==first.size()+2 && layer(0)["text"]==caption(),"redo in middle");
    key(Qt::Key_Z,Qt::ControlModifier);key(Qt::Key_Z,Qt::ControlModifier);
    check(caption()==first && layer(1)==initial[1],"separate edits correctly undone");
    key(Qt::Key_F8);key(Qt::Key_F8);
    check(active()=="caption","F8 round trip preserves inspector");
    key(Qt::Key_Escape);check(active()=="page","Escape from text to canvas");
    key(Qt::Key_Right,Qt::ShiftModifier);
    check(layer(0)["x"]!=initial[0].toMap()["x"],"canvas arrows move selected layer");
    key(Qt::Key_Z,Qt::ControlModifier);
    check(db.slide()["layers"].toList()==initial,"undo canvas movement");
    wait(220);w->grabWindow().save("Canvas.png");
    click("backgroundMode");key(Qt::Key_F6);key(Qt::Key_F6);
    check(active()=="zoom","background inspector focus");
    key(Qt::Key_F8);key(Qt::Key_Escape);
    check(active()=="zoom","background inspector restored");
    click("ocrMode");key(Qt::Key_F6);key(Qt::Key_F6);
    check(active()=="readArea","OCR inspector focus without running OCR");
    click("textMode");key(Qt::Key_F6);
    key(Qt::Key_F6);key(Qt::Key_F6);
    check(active()=="page","F6 round trip");
    tabToLayer(1);key(Qt::Key_Escape);
    check(active()=="page" && db.selected==1,"select second by keyboard and return");
    key(Qt::Key_F6);
    check(active()=="caption" && caption()==layer(1)["text"],"inspector matches layer");
    key(Qt::Key_A,Qt::ControlModifier);
    w->grabWindow().save("Inspector.png");
    key(Qt::Key_F8);key(Qt::Key_Right);key(Qt::Key_Escape);
    check(active()=="page" && db.project["current"]==1 && db.selected==0,"different slide exits to canvas");
    key(Qt::Key_F8);key(Qt::Key_Home);key(Qt::Key_Escape);
    check(active()=="page" && db.project["current"]==0 && db.slide()["layers"].toList()==initial,"return to intact slide");
    click("exportAll");key(Qt::Key_F8);check(get("exportSummary") && get("caption"),"export dialog blocks preview");
    key(Qt::Key_Escape);check(!get("exportSummary"),"Escape closes export dialog");
    auto destination=QDir::current().absoluteFilePath("output");
    db.output(QUrl::fromLocalFile(destination),false);
    QElapsedTimer timer;timer.start();
    while(!db.busy.isEmpty() && timer.elapsed()<30000) wait(30);
    wait(250);
    auto folders=QDir(destination).entryList(QDir::Dirs|QDir::NoDotAndDotDot);
    check(folders.size()==1 && get("exportDoneCount"),"PNG export completed");
    QImage image(destination+"/"+folders.first()+"/001.png");
    check(image.size()==QSize(1000,1250),"decoded PNG 1000x1250");
    click("closeExportDone");
    return 0;
}


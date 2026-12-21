#pragma once
#include <QBuffer>
#include <QImageReader>
inline int separateCheck(QQuickWindow *w, Studio &db, bool again) {
    int width=qEnvironmentVariableIntValue("TG_SEPARATE");
    w->resize(width,width==1024?680:768);
    QTest::qWait(550);
    qInfo()<<"Qt real local OCR, synthetic art"<<w->size()<<"restart"<<again;
    auto get=[&](QString key){return lookup(w->contentItem(),key);};
    auto check=[&](bool ok,QString label){
        if(!ok) {
            qCritical()<<"FAIL"<<label<<db.notice;
            w->grabWindow().save("failure.png");
            exit(1);
        }
        qInfo().noquote()<<"PASS"<<label;
    };
    auto center=[&](QString name){
        auto it=get(name);
        if (!it || !it->isEnabled())check(false,"missing "+name);
        return it->mapToScene(it->boundingRect().center()).toPoint();
    };
    auto click=[&](QString name){
        QTest::mouseClick(w,Qt::LeftButton,{},center(name));QTest::qWait(115);
    };
    auto wait=[&]{
        QElapsedTimer clock;clock.start();
        while(!db.busy.isEmpty() && clock.elapsed()<150000)QTest::qWait(60);
        if(!db.busy.isEmpty())check(false,"timeout");
        QTest::qWait(280);
    };
    auto hash=[](QString name){
        QFile f(name);
        return f.open(QIODevice::ReadOnly)?QCryptographicHash::hash(f.readAll(),QCryptographicHash::Sha256):QByteArray();
    };
    auto shot=[&](QString file){QTest::qWait(270);if(!w->grabWindow().save(file+".png"))check(false,"grab window");};
    auto checked=[&]{return get("separate")->property("checked").toBool();};
    auto layers=[&]{return db.slide()["layers"].toList();};
    auto slides=[&]{return db.project["slides"].toList();};
    auto img=[&]{return db.slide()["image"].toMap();};
    auto at=[&](int i){
        auto page=get("page");
        const auto b=db.layerFrame(i).center();
        return page->mapToScene({b.x()*page->width(),b.y()*page->height()}).toPoint();
    };
    auto drag=[&](QPoint from,QPoint delta){
        QTest::mousePress(w,Qt::LeftButton,{},from);
        QTest::mouseMove(w,from+delta/2,40);
        QTest::mouseMove(w,from+delta,40);
        QTest::mouseRelease(w,Qt::LeftButton,{},from+delta);
        QTest::qWait(170);
    };
    auto local=[&](QString f){return QDir::current().absoluteFilePath(f);};
    auto drop=[&](QString file){
        QMimeData data;data.setUrls({QUrl::fromLocalFile(local(file))});
        auto pos=center("drop");
        QDragEnterEvent enter(pos, Qt::CopyAction,&data,Qt::LeftButton,{});
        QCoreApplication::sendEvent(w,&enter);
        QDragMoveEvent move(pos, Qt::CopyAction,&data,Qt::LeftButton,{});
        QCoreApplication::sendEvent(w,&move);
        QDropEvent event(pos, Qt::CopyAction,&data,Qt::LeftButton,{});
        QCoreApplication::sendEvent(w,&event);
        QTest::qWait(140);
        check(db.pending.size()==1,"drop "+file);
    };
    auto exportOne=[&](QString dir){
        if(db.project.value("current").toInt()<0) db.saveSlide(true);
        else if(db.slideDirty()) db.saveSlide(false);
        click("exportAll");QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(160);
        db.output(QUrl::fromLocalFile(local(dir)),false);wait();
        const auto out=QDir(dir).entryList(QDir::Dirs|QDir::NoDotAndDotDot);
        check(out.size()==1 && get("exportDoneCount"),"PNG "+dir);
        click("closeExportDone");
        return dir+"/"+out[0]+"/001.png";
    };
    if (!again && db.catalog.size()==1) {
        click("project0");wait();
        auto old=db.project;
        check(!old.contains("separateText"),"old v1 lacks split flag");
        click("extra");
        check(!checked() && db.project==old,"legacy import defaults off, no migration");
        for (auto item:get("commit")->parentItem()->childItems())
            if(item->property("text").toString()=="Отмена"){
                QTest::mouseClick(w,Qt::LeftButton,{},item->mapToScene(item->boundingRect().center()).toPoint());
                break;
            }
        QTest::qWait(250);
        click("home");QTest::qWait(300);
    }
    if(again) {
        int index=0;
        while(index<db.catalog.size() && !db.catalog[index].toMap()["separateText"].toBool()) ++index;
        click("project"+QString::number(index));wait();
        QFile f("state.json");
        check(f.open(QIODevice::ReadOnly) && QJsonDocument::fromJson(f.readAll())==QJsonDocument::fromVariant(db.project),"restart state identical");
        click("extra");check(checked(),"default stored after restart");
        drop("Paper.png");click("separate");click("commit");wait();
        click("home");QTest::qWait(330);
        click("createTop");check(!checked(),"new project has independent defaults");
        drop("Ridge.png");click("commit");wait();
        check(!db.project.value("separateText").toBool() && db.project["assets"].toList().size()==1 &&
              layers().size()==1 && layers().first().toMap()["text"].toString().isEmpty() &&
              db.project["texts"].toList().size()==1,"ordinary import unchanged, OCR in library only");
        click("extra");check(!checked(),"additional defaults off");click("separate");
        drop("Ridge.png");click("commit");wait();
        check(slides().isEmpty() && db.project["importDrafts"].toList().last().toMap()["layers"].toList().size()==2 &&
              !db.project["separateText"].toBool(),"one-off split in ordinary project");
        click("extra");check(!checked(),"override stays local to batch");
        return 0;
    }
    QImage art(1800,2200,QImage::Format_RGB32);
    art.fill(QColor("#ceddd9"));
    QPainter pen(&art);
    pen.setRenderHint(QPainter::Antialiasing);
    pen.setPen(Qt::NoPen);
    pen.setBrush(QColor("#fff1cc"));pen.drawEllipse(QPoint(1180,1310),345,345);
    for(int band=0;band<4;band++){
        pen.setBrush(QColor(QStringList{"#cf7967","#8c5056","#562f43","#2d2236"}[band]));
        QPolygonF ridge;
        ridge<<QPointF(0,2200);
        for(int x=0;x<=1800;x+=5)ridge<<QPointF(x,1410+band*205+145*std::sin(x/265.+band*1.4)+62*std::cos(x/159.+band));
        ridge<<QPointF(1800,2200);
        pen.drawPolygon(ridge);
    }
    QFont font("DejaVu Sans");font.setPixelSize(148);font.setBold(true);
    pen.setFont(font);pen.setPen(QColor("#301f2e"));
    pen.drawText(QRect(0,285,1800,260),Qt::AlignCenter,"ГОРНЫЙ ВЕТЕР");
    font.setPixelSize(98);font.setBold(false);pen.setFont(font);
    pen.drawText(QRect(0,590,1800,190),Qt::AlignCenter,"FIELD NOTES");
    pen.end();art.save("Ridge.png");
    QImage blank(1100,1400,QImage::Format_RGB32);
    blank.fill(QColor("#f5ccbb"));blank.save("Paper.png");
    const auto digest=hash("Ridge.png");
    click("createTop");check(!checked(),"new split opt-in");
    click("titleInput");QGuiApplication::clipboard()->setText("Дневник экспедиции");
    QTest::keyClick(w,Qt::Key_V,Qt::ControlModifier);
    auto split=get("separate"), ocr=get("ocr");
    check(ocr && split && ocr->property("checked").toBool(),"checkbox states start unchanged");
    auto focus=[&](QQuickItem *item){item->forceActiveFocus(Qt::TabFocusReason);QTest::qWait(55);check(item->hasActiveFocus(),"visible keyboard checkbox focus "+item->objectName());};
    focus(ocr);
    QTest::keyClick(w,Qt::Key_Space);
    check(!ocr->property("checked").toBool(),"space toggles OCR");
    focus(split);
    QTest::keyClick(w,Qt::Key_Space);
    check(checked() && !ocr->isEnabled() && ocr->property("checked").toBool(),"space toggles split and restores required OCR");
    QTest::keyClick(w,Qt::Key_Space);
    check(!checked() && ocr->isEnabled(),"second space turns off split");
    click("separate");drop("Ridge.png");
    check(checked() && !get("ocr")->isEnabled(),"split requires OCR");
    shot("Create");click("commit");
    if(!db.busy.isEmpty()) {
        check(!w->close() && w->isVisible(),"close protected during OCR");
    }
    wait();
    qInfo()<<"Draft"<<db.project["texts"].toList().value(0).toMap()["text"]<<"layers"<<layers().size();
    check(img().contains("original") && slides().isEmpty() && layers().size()==2 &&
          db.project["assets"].toList().size()==2 && db.project["separateText"].toBool(),"two OCR rows on one clean slide");
    auto photo=img();
    QImage clean(db.path+photo["file"].toString());
    auto words=db.project["assets"].toList()[1].toMap()["words"].toList();
    check(hash(db.path+photo["original"].toString())==digest && clean.size()==art.size() &&
          words.size()==4,"original preserved and four words joined");
    int dark=0,outside=0;
    for(int y=0;y<art.height();y++)for(int x=0;x<art.width();x++){
        if(y<950 && qGray(clean.pixel(x,y))<160)++dark;
        if((y>=950 || y<200) && art.pixel(x,y)!=clean.pixel(x,y))++outside;
    }
    qInfo()<<"Residual dark pixels, outside changes"<<dark<<outside;
    check(dark==0 && outside==0,"clean text area and landscape unchanged");
    for(int y=0;y<900;y+=2)for(int x=0;x<art.width();x+=2)
        if(clean.pixel(x,y)!=art.pixel(0,0))check(false,"solid fill");
    check(true,"flat field restored without seams");
    for(int i=0;i<2;++i){
        QRect box;
        for(int j=0;j<2;j++){
            auto word=words[2*i+j].toMap();
            box|=QRect(word["x"].toInt(),word["y"].toInt(),word["w"].toInt(),word["h"].toInt());
        }
        auto actual=db.layerFrame(i).center();
        check(qAbs(actual.x()*art.width()-QRectF(box).center().x())<1 &&
              qAbs(actual.y()*art.height()-QRectF(box).center().y())<1,"OCR center within 1 px");
    }
    QTest::mouseDClick(w,Qt::LeftButton,{},at(0));QTest::qWait(150);
    check(get("caption")->hasActiveFocus() && get("caption")->property("selectedText").toString()=="ГОРНЫЙ ВЕТЕР","double-click selects active text");
    QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(150);
    QTest::mouseDClick(w,Qt::LeftButton,{},at(1));QTest::qWait(150);
    check(get("caption")->hasActiveFocus() && db.selected==1,"double-click edits chosen line");
    QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(150);
    if(get("layerPicker")) { click("layerPicker"); QTest::qWait(180); }
    if(get("mark0")) click("mark0"); else db.mark(0,true);
    check(db.selection().size()==2,"check in layer list selects group");
    QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(140);db.select(0);
    auto fit=exportOne("fit");auto before=db.slide();
    click("viewIn");click("viewIn");click("hand");
    const auto start=get("page")->position();
    drag(center("viewport"),{44,-55});
    check(get("page")->position()!=start && get("viewport")->property("factor").toDouble()>1.9,"pan at 196 percent");
    auto zoom=exportOne("zoom");
    check(db.slide()==before && !hash(fit).isEmpty() && hash(fit)==hash(zoom),"same PNG after zoom and pan");
    click("ocrMode");click("seeOriginal");QTest::qWait(310);
    check(get("photoView")->property("source").toUrl().toLocalFile()==db.path+img()["original"].toString(),"zoomed original in OCR");
    check(get("photoView")->property("status").toInt()==1,"detail image decoded");
    click("fit");
    auto page=get("page");
    auto cropStart=page->mapToScene(QPointF(page->width()*.07,page->height()*.10)).toPoint();
    drag(cropStart,QPoint(int(page->width()*.86),int(page->height()*.17)));
    click("readArea");wait();
    check(get("recognizedOcr") && get("recognizedOcr")->property("text").toString().contains("ВЕТЕР"),"manual region OCR on preserved original");
    click("discardOcr");click("textMode");QTest::qWait(190);
    auto pt=center("viewport");
    QWheelEvent wheel(pt,w->mapToGlobal(pt),QPoint(),QPoint(0,120),Qt::NoButton,Qt::ControlModifier,Qt::NoScrollPhase,false);
    QCoreApplication::sendEvent(w,&wheel);QTest::qWait(120);
    check(get("viewport")->property("factor").toDouble()>1 && db.slide()==before,"Ctrl wheel changes only view");
    click("fit");
    QTest::mouseClick(w,Qt::LeftButton,{},at(0));
    QTest::mouseClick(w,Qt::LeftButton,Qt::ShiftModifier,at(1));QTest::qWait(110);
    check(db.selection().size()==2 && db.selected==1,"Shift-click group");
    const auto prior=layers();
    drag(at(1),{16,36});
    const auto moved=layers();
    const auto delta=[&](int i,QString k){return moved[i].toMap()[k].toDouble()-prior[i].toMap()[k].toDouble();};
    check(delta(0,"y")>.04 && qAbs(delta(0,"y")-delta(1,"y"))<1e-8 &&
            qAbs(delta(0,"x")-delta(1,"x"))<1e-8,"rigid group drag");
    click("editorUndo");check(layers()==prior,"undo whole drag");
    click("editorRedo");check(layers()==moved,"redo whole drag");
    QTest::mouseMove(w,QPoint(width/2,14));QTest::qWait(400);shot("Layers");
    click("extra");check(checked(),"additional defaults on");
    click("separate");drop("Paper.png");click("commit");wait();
    check(slides().size()==1 && layers()==moved && !db.project["importDrafts"].toList()[1].toMap()["image"].toMap().contains("original"),"batch off preserves layers");
    db.saveSlide(false);
    db.action("useImportDraft",1);
    db.saveSlide(true);
    db.choose(0);
    db.mark(1,true);
    click("cutLayers");
    check(layers().size()==1 && layers()[0].toMap()["text"].toString().isEmpty(),"cut to empty placeholder");
    click("slide1");click("pasteLayers");
    check(layers()==moved && db.selection().size()==2,"paste to different slide keeps styles and coordinates");
    click("editorUndo");click("editorUndo");
    check(db.project["current"]==0 && layers()==moved,"undo paste and cut restores source");
    click("copyLayers");click("slide1");QTest::keyClick(w,Qt::Key_V,Qt::ControlModifier);QTest::qWait(110);
    check(layers()==moved && slides()[0].toMap()["layers"].toList()==moved,"copy between slides");
    click("bg0");check(layers()==moved && img()==photo,"replace background without dropping layers");
    click("extra");check(checked(),"batch override did not change default");
    drop("Ridge.png");click("commit");wait();
    const auto imports=[&]{ return db.project.value("importDrafts").toList(); };
    check(imports().size()==3 && imports()[2].toMap()["layers"].toList().size()==2,"additional split");
    // A JPEG stored sideways with EXIF orientation 6 must align after decoding.
    auto sideways=art.transformed(QTransform().rotate(-90));
    QByteArray jpg;QBuffer buffer(&jpg);buffer.open(QIODevice::WriteOnly);
    sideways.save(&buffer,"JPEG",96);buffer.close();
    jpg.insert(2,QByteArray::fromHex("ffe1002245786966000049492a0008000000010012010300010000000600000000000000"));
    QFile oriented("Oriented.jpg");oriented.open(QIODevice::WriteOnly);oriented.write(jpg);oriented.close();
    const auto jpgHash=hash("Oriented.jpg");
    click("extra");drop("Oriented.jpg");click("commit");wait();
    auto rotated=imports().last().toMap();
    auto orientedImage=rotated["image"].toMap();
    check(imports().size()==4 && orientedImage["w"]==1800 && orientedImage["h"]==2200 &&
          rotated["layers"].toList().size()==2 && hash("Oriented.jpg")==jpgHash &&
          qAbs(rotated["layers"].toList().first().toMap()["y"].toDouble()-prior[0].toMap()["y"].toDouble())<.01,
          "EXIF rotated JPEG rows and dimensions match upright PNG");
    click("extra");drop("Paper.png");click("commit");wait();
    check(imports().size()==5 && db.notice.contains("Нет текста OCR") &&
          imports().last().toMap()["layers"].toList()[0].toMap()["text"].toString().isEmpty(),"blank OCR fallback with explicit warning");
    // A low-alpha strip inside a word makes automatic repair unsafe.
    auto transparent=art.convertToFormat(QImage::Format_ARGB32);
    for(int x=0;x<art.width();++x)transparent.setPixelColor(x,415,QColor(90,60,50,170));
    transparent.save("Transparent.png");
    click("extra");drop("Transparent.png");click("commit");wait();
    check(imports().size()==6 && db.notice.contains("Не удалось") &&
          !imports().last().toMap()["image"].toMap().contains("original") &&
          imports().last().toMap()["layers"].toList().first().toMap()["text"].toString().isEmpty(),
          "unsafe cleanup leaves original only, no duplicate overlay");
    check(hash("Ridge.png")==digest && db.flush(),"file unchanged and saved");
    QFile state("state.json");state.open(QIODevice::WriteOnly);state.write(QJsonDocument::fromVariant(db.project).toJson());state.close();
    db.home();QTest::qWait(360);
    return 0;
}

#pragma once
#include "scene.h"
#include <QClipboard>
#include <QCryptographicHash>
#include <QDropEvent>
#include <QElapsedTimer>
#include <QMimeData>
#include <QQuickItem>
#include <QtTest/QTest>

inline QQuickItem *lookup(QQuickItem *it, QString name) {
    if (it->objectName() == name && it->isVisible())
        return it;
    for (auto child : it->childItems())
        if (auto item = lookup(child, name))
            return item;
    return nullptr;
}

#include "menu.h"
#include "keyboard.h"
#include "album.h"
#include "workspace.h"
#include "xCheck.h"
#include "urlCheck.h"
#include "separate.h"
#include "carousel.h"
#include "panels.h"
#include "editor21.h"
#include "ribbon23.h"
#include "compact24.h"
#include "explicitSlides.h"
#include "layers27.h"
#include "layers28.h"
#include "settings30.h"
#include "author34.h"
#include "exit35.h"
#include "watch37.h"
#include "themesLocales.h"
#include "floatingCaption.h"
#include "layerMenus.h"
#include "projectTransition.h"
int checks(QQuickWindow *w, Studio &db, bool again) {
    if(qEnvironmentVariableIsSet("TG_PROJECT_TURN"))return projectTransitionCheck(w,db);
    if(qEnvironmentVariableIsSet("TG_LAYER_MENUS"))return layerMenusCheck(w,db);
    if(qEnvironmentVariableIsSet("TG_FLOATING_CAPTION"))return floatingCaptionCheck(w,db);
    if(qEnvironmentVariableIsSet("TG_THEMES_LOCALES"))return themesLocalesCheck(w,db);
    if(qEnvironmentVariableIsSet("TG_WATCH37"))return watch37Check(w,db);
    if(qEnvironmentVariableIsSet("TG_EXIT35"))return exit35Check(w,db);
    if(qEnvironmentVariableIsSet("TG_AUTHOR34"))return author34Check(w,db);
    if(qEnvironmentVariableIsSet("TG_SETTINGS30") || qEnvironmentVariableIsSet("TG_SETTINGS29") || qEnvironmentVariableIsSet("TG_SETTINGS28")) return settings30Check(w,db);
    if(qEnvironmentVariableIsSet("TG_LAYERS28"))return layers28Check(w,db);
    if(qEnvironmentVariableIsSet("TG_LAYERS27"))return layers27Check(w,db);
    if(qEnvironmentVariableIsSet("TG_COMPACT24"))return compact24Check(w,db);
    if(qEnvironmentVariableIsSet("TG_RIBBON23"))return ribbon23Check(w,db);
    if(qEnvironmentVariableIsSet("TG_EDITOR21"))return editor21Check(w,db,again);
    if(qEnvironmentVariableIsSet("TG_EXPLICIT_SLIDES"))return explicitSlidesCheck(w,db,again);
    if(qEnvironmentVariableIsSet("TG_PANELS"))return panelsCheck(w,db,again);
    if(qEnvironmentVariableIsSet("TG_CAROUSEL"))return carouselCheck(w,db,again);
    if(qEnvironmentVariableIsSet("TG_SEPARATE"))return separateCheck(w,db,again);
    if(qEnvironmentVariableIsSet("TG_URL"))return urlCheck(w,db,again);
    if(qEnvironmentVariableIsSet("TG_X"))return xCheck(w,db,again);
    if(qEnvironmentVariableIsSet("TG_WORKSPACE"))return workspaceCheck(w,db);
    if(qEnvironmentVariableIsSet("TG_ALBUM")) return albumCheck(w,db,again);
    if(qEnvironmentVariableIsSet("TG_FOCUS")) return keyboardCheck(w,db);
    if(qEnvironmentVariableIsSet("TG_MENU_CASE"))return menuCheck(w,db);
    QTest::qWait(550);
    auto shot = [&](QString name) {
        QTest::qWait(450);
        return w->grabWindow().save(name + ".png");
    };
    auto fail = [&](QString name) {
        qCritical() << "FAIL" << name << db.notice;
        shot("error");
        return 1;
    };
    auto point = [&](QString name) {
        auto item = lookup(w->contentItem(), name);
        if (!item) {
            qCritical() << "missing control" << name;
            return QPoint(0, 0);
        }
        return item->mapToScene(item->boundingRect().center()).toPoint();
    };
    auto click = [&](QString name) {
        auto p = point(name);
        if (!p.isNull())
            QTest::mouseClick(w, Qt::LeftButton, {}, p);
        QTest::qWait(40);
    };
    auto paste = [&](QString name, QString text) {
        click(name);
        QGuiApplication::clipboard()->setText(text);
        QTest::keyClick(w, Qt::Key_A, Qt::ControlModifier);
        QTest::keyClick(w, Qt::Key_V, Qt::ControlModifier);
        QTest::qWait(30);
    };
    auto wait = [&]() {
        QElapsedTimer t;
        t.start();
        while (!db.busy.isEmpty() && t.elapsed() < 180000)
            QTest::qWait(30);
        QTest::qWait(300);
    };
    auto drop = [&](QList<QUrl> urls) {
        QMimeData data;
        data.setUrls(urls);
        QPoint p = point("drop");
        QDragEnterEvent enter(p, Qt::CopyAction, &data, Qt::LeftButton, {});
        QCoreApplication::sendEvent(w, &enter);
        QDragMoveEvent move(p, Qt::CopyAction, &data, Qt::LeftButton, {});
        QCoreApplication::sendEvent(w, &move);
        QDropEvent e(p, Qt::CopyAction, &data, Qt::LeftButton, {});
        QCoreApplication::sendEvent(w, &e);
        QTest::qWait(240);
    };
    auto current = [&]() { return db.slide()["layers"].toList().value(0).toMap(); };
    auto createSlidesFromImports = [&]() {
        const auto count=db.project.value("importDrafts").toList().size();
        for (int i=0;i<count;++i) {
            db.action("useImportDraft",i);
            db.saveSlide(true);
        }
        db.choose(0);
        QTest::qWait(250);
    };
    auto digest = [](QString file) {
        QFile f(file);
        f.open(QIODevice::ReadOnly);
        return QCryptographicHash::hash(f.readAll(), QCryptographicHash::Sha256);
    };
    QString base = QDir::currentPath() + "/check/";
    QString dir = base + "originals/";
    auto title = QString("Там, где горы\nкасаются неба");
    if (!again)
        samples(dir);
    if (qEnvironmentVariableIsSet("TG_EDITOR_FLOW")) {
        QImage ocrArt(1000,1250,QImage::Format_RGB32);
        ocrArt.fill(QColor("#f6dcc0"));
        QPainter ink(&ocrArt);
        QFont label("DejaVu Sans");
        label.setPixelSize(88);
        label.setBold(true);
        ink.setFont(label);
        ink.setPen(QColor("#391e2c"));
        ink.drawText(ocrArt.rect(),Qt::AlignCenter,"ЯНВАРЬ");
        ink.end();
        ocrArt.save(dir+"0.png");
    }

    QStringList paths;
    QList<QUrl> urls;
    QList<QByteArray> hashes;
    for (int i = 0; i < 10; i++) {
        QString f = dir + QString::number(i) + QStringList{".png", ".jpg", ".webp"}[i % 3];
        paths << f;
        urls << QUrl::fromLocalFile(f);
        hashes << digest(f);
    }
    if(qEnvironmentVariableIsSet("TG_STRESS")) {
        w->resize(1024,680);
        QTest::qWait(320);
        click("createTop");
        paste("titleInput","64 слайда");
        click("ocr");
        QList<QUrl> many;
        for(int i=0;i<64;i++){
            const auto file=base+QString("source-%1.png").arg(i,2,10,QChar('0'));
            if(!QFile::copy(paths[0],file))
                return fail("fixture for 64 slides");
            many << QUrl::fromLocalFile(file);
        }
        drop(many);
        QElapsedTimer time;
        time.start();
        click("commit"); wait();
        if(db.project["importDrafts"].toList().size()!=64 || !db.project["slides"].toList().isEmpty())
            return fail("64 drafts did not import independently");
        const auto importMs=time.elapsed();
        createSlidesFromImports();
        paste("materialSearch","there-is-no-such-name");
        if(!lookup(w->contentItem(),"materialEmpty"))
            return fail("search empty state");
        click("clearMaterialSearch");
        if(lookup(w->contentItem(),"materialEmpty"))
            return fail("clear search restores 64 materials");
        click("textMaterials");
        if(!lookup(w->contentItem(),"materialEmpty"))
            return fail("no-text guidance");
        click("editorPreview");
        QTest::keyClick(w,Qt::Key_End);
        QTest::qWait(250);
        if(db.project["current"].toInt()!=63)
            return fail("jump to last of 64");
        QTest::keyClick(w,Qt::Key_Home);
        if(db.project["current"].toInt()!=0)
            return fail("jump to first of 64");
        QTest::keyClick(w,Qt::Key_Escape);
        for(int i=0;i<24;i++) {
            db.choose((i*17)%64);
            db.changeBg((i*9)%64);
            QTest::qWait(12);
        }
        const int chosen=db.project["current"].toInt();
        const auto first=db.project["slides"].toList().size();
        if(first!=64)
            return fail("64-slide count after navigation and changes");
        time.restart();
        db.output(QUrl::fromLocalFile(base+"large-export"),false);
        wait();
        const auto folders=QDir(base+"large-export").entryList(QDir::Dirs|QDir::NoDotAndDotDot);
        if(folders.size()!=1 ||
            QDir(base+"large-export/"+folders[0]).entryList({"*.png"}).size()!=1 ||
            !QFile::exists(base+"large-export/"+folders[0]+QString("/%1.png").arg(chosen+1,3,10,QChar('0'))))
            return fail("selected export from large project");
        qInfo()<<"PASS 64 slides; timed import ms"<<importMs<<"; one-PNG export with settle ms"<<time.elapsed();
        return 0;
    }
    if(qEnvironmentVariableIsSet("TG_EDITOR_FLOW")) {
        w->resize(1366,768);
        QTest::qWait(320);
        click("createTop");
        paste("titleInput","Письма из гор");
        auto create=lookup(w->contentItem(),"commit");
        auto fetch=lookup(w->contentItem(),"fetch");
        if(!create || create->isEnabled() || !fetch || fetch->isEnabled())
            return fail("empty import cannot submit");
        drop({urls[0],urls[1],urls[2]});
        drop({urls[0]});
        if(db.pending.size()!=3)
            return fail("same path not queued twice");
        paste("linkInput","https://t.me/c/12/14");
        click("fetch");
        auto inlineError=lookup(w->contentItem(),"importFeedback");
        if (!inlineError || !inlineError->property("text").toString().contains("публичный") ||
            fetch->property("text").toString()!="Повторить" || db.pending.size()!=3)
            return fail("private link produces inline error without losing local app inputs");
        shot("EditorImportError");
        click("commit"); wait();
        if(db.project["texts"].toList().size()!=3)
            return fail("OCR created 3 independent sources");
        createSlidesFromImports();
        paste("caption","Там, где горы\nкасаются неба");
        auto textBefore=current();
        click("bg1");
        if(current()!=textBefore || db.slide()["image"]!=db.project["assets"].toList().at(1))
            return fail("switch changes background, not text or its placement");
        shot("EditorWide");
        click("textMaterials");
        click("draftAdd0");
        auto layers=db.slide()["layers"].toList();
        if(layers.size()!=2 || layers.first().toMap()!=textBefore || layers.last().toMap()["text"]==textBefore["text"])
            return fail("OCR inserted from another source without replacing own text");
        if(!layers.last().toMap()["text"].toString().contains("ЯНВАРЬ"))
            return fail("text must come from the first source, background from the second");
        auto retained=layers.last().toMap();
        shot("EditorMaterials");
        const auto savedComposition=db.slide();
        db.action("auto");
        const auto proposed=db.slide()["layers"].toList().last().toMap();
        auto onlyStyle=[](Map layer){ layer.remove("x");layer.remove("y");return layer; };
        if (proposed==retained || onlyStyle(proposed)!=onlyStyle(retained) ||
            db.slide()["image"]!=savedComposition["image"])
            return fail("auto only relocates text and respects original art");
        db.action("undo");
        if (db.slide()!=savedComposition)
            return fail("auto reversible with one undo");

        paste("materialSearch","2.webp");
        if (lookup(w->contentItem(),"draftAdd0") || !lookup(w->contentItem(),"draftAdd2"))
            return fail("filtered text source indices");
        click("clearMaterialSearch");
        click("backgroundMaterials");
        paste("materialSearch","2.webp");
        if (lookup(w->contentItem(),"bg0") || !lookup(w->contentItem(),"bg2"))
            return fail("filtered background indices");
        click("clearMaterialSearch");
        click("textMaterials");

        click("editorUndo");
        if (db.slide()["layers"].toList().size() != 1 || current()!=textBefore)
            return fail("undo composition");
        click("editorRedo");
        if (db.slide()["layers"].toList().last().toMap()!=retained)
            return fail("redo composition");
        auto canvas=lookup(w->contentItem(), "page");
        const auto frame=db.layerFrame(0);
        const QPoint hit=canvas->mapToScene(QPointF(frame.center().x()*canvas->width(),frame.center().y()*canvas->height())).toPoint();
        QTest::mouseClick(w,Qt::LeftButton,{},hit);
        if(db.selected!=0 || !lookup(w->contentItem(),"layerBounds"))
            return fail("click highlights the correct layer");
        const auto original=current()["x"].toDouble();
        QTest::keyClick(w,Qt::Key_Right,Qt::ShiftModifier);
        if(current()["x"].toDouble()<=original)
            return fail("nudge selected layer");
        QTest::keyClick(w,Qt::Key_Z,Qt::ControlModifier);
        if(current()["x"].toDouble()!=original)
            return fail("keyboard undo restores nudge");
        db.select(1);
        QTest::qWait(70);
        auto active = [&] { return db.slide()["layers"].toList().value(db.selected).toMap(); };
        if (!lookup(w->contentItem(),"compactLayerCommands")) click("layerMenu"+QString::number(db.selected));
        click("layerDuplicate");
        if (db.selected != 2 || db.slide()["layers"].toList().size() != 3 ||
            active() != retained)
            return fail("duplicate selects exact copy without touching other layers");
        if (!lookup(w->contentItem(),"compactLayerCommands")) click("layerMenu"+QString::number(db.selected));
        click("layerBackward");
        if (db.selected != 1)
            return fail("layer moves backwards with selection");
        if (!lookup(w->contentItem(),"compactLayerCommands")) click("layerMenu"+QString::number(db.selected));
        click("layerBackward");
        if (db.selected != 0 || db.slide()["layers"].toList().at(1).toMap() != textBefore)
            return fail("layer order after crossing distinct text");
        if (!lookup(w->contentItem(),"compactLayerCommands")) click("layerMenu"+QString::number(db.selected));
        click("layerForward");
        if (db.selected != 1 || db.slide()["layers"].toList().first().toMap() != textBefore)
            return fail("layer moves forwards with selection");
        if (lookup(w->contentItem(),"compactLayerCommands")) QTest::keyClick(w,Qt::Key_Escape);
        click("editorUndo");
        click("editorUndo");
        click("editorUndo");
        click("editorUndo");
        if (db.slide() != savedComposition || db.selected != 1)
            return fail("four atomic undo steps restore original order and selection");
        if (!lookup(w->contentItem(),"compactLayerCommands")) click("layerMenu"+QString::number(db.selected));
        click("layerHide");
        if (!active().value("hidden").toBool() || !db.layerFrame(1).isEmpty())
            return fail("hidden layer stays editable but has no hitbox");
        auto hidden = db.slide();
        auto removed = hidden;
        removed["layers"] = List{textBefore};
        QImage flat(1000,1250,QImage::Format_ARGB32_Premultiplied);
        flat.fill(Qt::black);
        if (Project::render(flat,hidden) != Project::render(flat,removed) ||
            Project::render(flat,hidden) == Project::render(flat,savedComposition))
            return fail("hidden layer omitted by the PNG renderer");
        if (!db.flush())
            return fail("layer visibility flush");
        shot("EditorLayers");
        click("editorUndo");
        if (db.slide() != savedComposition || db.selected != 1)
            return fail("undo restores visibility with exact data");
        click("editorRedo");
        if (!active().value("hidden").toBool())
            return fail("redo hides selected layer");
        if (!lookup(w->contentItem(),"compactLayerCommands")) click("layerMenu"+QString::number(db.selected));
        click("layerHide");
        if (active().value("hidden").toBool() || db.layerFrame(1).isEmpty())
            return fail("show brings back hitbox");

        click("backgroundMode");
        if(lookup(w->contentItem(),"caption") || !lookup(w->contentItem(),"zoom"))
            return fail("background inspector excludes text");
        shot("EditorBackground");
        click("ocrMode");
        if(lookup(w->contentItem(),"zoom") || !lookup(w->contentItem(),"readArea"))
            return fail("OCR tools have a dedicated inspector");
        shot("EditorOCR");
        db.choose(0);
        click("backgroundMaterials");
        click("bg0");
        auto ocrPage=lookup(w->contentItem(),"page");
        const auto start=ocrPage->mapToScene(QPointF(ocrPage->width()*.19,ocrPage->height()*.39)).toPoint();
        const auto end=ocrPage->mapToScene(QPointF(ocrPage->width()*.81,ocrPage->height()*.61)).toPoint();
        const auto originalOcrLayers=db.slide()["layers"].toList();
        const auto originalOcrCount=db.project["texts"].toList().size();
        auto runOcr=[&](){
            QTest::mousePress(w,Qt::LeftButton,{},start);
            QTest::mouseMove(w,end,60);
            QTest::mouseRelease(w,Qt::LeftButton,{},end);
            click("readArea");
            wait();
        };
        runOcr();
        auto review=lookup(w->contentItem(),"recognizedOcr");
        if (!review || !review->property("text").toString().contains("ЯНВАРЬ") ||
            db.project["texts"].toList().size()!=originalOcrCount)
            return fail("OCR review is separate from project");
        QTest::keyClick(w,Qt::Key_F8);
        QTest::keyClick(w,Qt::Key_Z,Qt::ControlModifier);
        QTest::qWait(100);
        if (!lookup(w->contentItem(),"recognizedOcr") || db.slide()["layers"].toList()!=originalOcrLayers)
            return fail("OCR modal isolates canvas keyboard shortcuts");
        click("discardOcr");
        if (db.project["texts"].toList().size()!=originalOcrCount)
            return fail("discard OCR adds nothing");
        runOcr();
        paste("recognizedOcr","Январь в горах");
        shot("EditorOcrReview");
        click("saveOcr");
        if (db.project["texts"].toList().first().toMap()["text"]!="Январь в горах" ||
            db.slide()["layers"].toList()!=originalOcrLayers)
            return fail("corrected OCR stored without altering slide");
        click("backgroundMaterials");
        click("bg1");

        w->resize(1024,680);
        click("textMode");
        if(!lookup(w->contentItem(),"caption") || db.slide()["layers"].toList().last().toMap()!=retained)
            return fail("text mode restores inspector and retains active layer");
        shot("EditorCompact");
        auto view=lookup(w->contentItem(),"page");
        const auto editorHeight=view->height();
        click("editorPreview");
        if(lookup(w->contentItem(),"caption") || !lookup(w->contentItem(),"page") ||
           lookup(w->contentItem(),"page")->height() <= editorHeight)
            return fail("preview enlarges art and hides inspector");
        QTest::keyClick(w,Qt::Key_End);
        if(db.project["current"].toInt()!=2)
            return fail("preview End goes to last slide");
        QTest::keyClick(w,Qt::Key_Home);
        if(db.project["current"].toInt()!=0)
            return fail("preview Home goes to first slide");
        shot("EditorPreview");
        QTest::keyClick(w,Qt::Key_Escape);
        QTest::qWait(150);
        if(!lookup(w->contentItem(),"caption"))
            return fail("Escape exits preview");
        const auto initial=db.project["slides"].toList();
        const auto handle=point("ribbonHandle0");
        const int pitch=point("slide1").x()-point("slide0").x();
        QTest::mousePress(w,Qt::LeftButton,{},handle);
        for(int distance=12; distance<=2*pitch; distance+=8)
            QTest::mouseMove(w,handle+QPoint(distance,0),30);
        QTest::mouseRelease(w,Qt::LeftButton,{},handle+QPoint(2*pitch,0));
        QTest::qWait(220);
        if(db.project["slides"].toList().value(2)!=initial.value(0))
            return fail("drag grip reorders final slide");
        click("editorUndo");
        if(db.project["slides"].toList()!=initial)
            return fail("undo drag reorder");
        const auto priorDraft = db.slide();
        click("saveNewSlide");
        if(db.project["slides"].toList().size()!=4 || current()["text"]!=priorDraft["layers"].toList().value(0).toMap()["text"])
            return fail("explicit slide captures current canvas");
        click("editorUndo");
        if(db.project["slides"].toList()!=initial)
            return fail("undo new slide");


        click("exportAll");
        auto exportText=lookup(w->contentItem(),"exportSummary");
        if(!exportText || !exportText->property("text").toString().contains("3"))
            return fail("export summary totals");
        click("exportOnlyTab");
        if(!exportText->property("text").toString().contains("1000"))
            return fail("export summary original resolution");
        click("exportAllTab");
        shot("EditorExport");
        QTest::keyClick(w,Qt::Key_Escape);
        QTest::qWait(150);
        if(lookup(w->contentItem(),"exportSummary"))
            return fail("cancel export returns to workspace");
        if (!db.flush())
            return fail("save before export error test");
        const auto beforeExport = db.project;
        const int beforeExportLayer = db.selected;
        const auto occupied = base+"occupied-export";
        {
            QFile f(occupied);
            if (!f.open(QIODevice::WriteOnly) || f.write("leave untouched") != 15)
                return fail("cannot make ordinary file where export expects folder");
        }
        const auto occupiedDigest = digest(occupied);
        db.output(QUrl::fromLocalFile(occupied),false);
        wait();
        if (!lookup(w->contentItem(),"exportFailureReason") ||
            lookup(w->contentItem(),"exportDoneCount") || digest(occupied)!=occupiedDigest)
            return fail("cannot export over existing file; keep it intact");
        click("exportRetry");
        auto retryMode = lookup(w->contentItem(),"exportSummary");
        if (!retryMode || !retryMode->property("text").toString().startsWith("Слайд "))
            return fail("retry remembers export mode");
        QTest::keyClick(w,Qt::Key_Escape);
        QTest::qWait(150);
        const auto missingAsset = db.path +
                db.project["slides"].toList().at(2).toMap()["image"].toMap()["file"].toString();
        if (!QFile::rename(missingAsset,missingAsset+".test-hold"))
            return fail("cannot temporarily hide third slide source");
        db.output(QUrl::fromLocalFile(base+"editor-export"),true);
        wait();
        const bool restored = QFile::rename(missingAsset+".test-hold",missingAsset);
        auto failedExport = lookup(w->contentItem(),"exportFailureReason");
        if (!restored || !failedExport ||
            !failedExport->property("text").toString().contains("слайда 3") ||
            !QDir(base+"editor-export").entryList(QDir::AllEntries|QDir::Hidden|QDir::NoDotAndDotDot).isEmpty())
            return fail("third slide failure removes entire temporary batch");
        if (db.project != beforeExport || db.selected != beforeExportLayer)
            return fail("failed export preserves project and focus selection");
        shot("EditorExportFailure");
        click("exportRetry");
        retryMode = lookup(w->contentItem(),"exportSummary");
        if (!retryMode || !retryMode->property("text").toString().startsWith("Файлов: 3"))
            return fail("retry remembers entire carousel");
        QTest::keyClick(w,Qt::Key_Escape);
        QTest::qWait(150);
        db.output(QUrl::fromLocalFile(base+"editor-export"),true);wait();
        auto savedInfo=lookup(w->contentItem(),"exportDoneCount");
        if(!savedInfo || !savedInfo->property("text").toString().contains("3"))
            return fail("export confirmation");
        click("closeExportDone");
        const auto entries=QDir(base+"editor-export").entryList(QDir::Dirs|QDir::NoDotAndDotDot);
        if(entries.size()!=1 || QDir(base+"editor-export/"+entries.first()).entryList({"*.png"}).size()!=3)
            return fail("exported three slides");
        qInfo()<<"PASS cross-source composition, distinct inspectors, 1366 + 1024, 3 PNG";
        return 0;
    }
    if (!again) {
        if (db.catalog.size())
            return fail("Use a fresh working directory");
        shot("Start");
        click("createTop");
        paste("titleInput", "Письма из гор");
        drop(urls);
        if (db.pending.size() != 10)
            return fail("drop");
        db.reorder(0, 1);
        if (db.pending.at(1) != urls[0])
            return fail("reorder");
        db.reorder(1, 0);
        shot("Import");
        click("commit");
        wait();
        if (db.project["importDrafts"].toList().size() != 10 || db.project["name"] != "Письма из гор" ||
            !db.project["slides"].toList().isEmpty())
            return fail("import without automatic saved slides");
        createSlidesFromImports();
        qInfo() << "import OK, OCR lists" << db.project["texts"].toList().size();
        if (!lookup(w->contentItem(), "caption"))
            return fail("editor");
        // The storyboard shows larger composed frames. Scroll the viewport
        // using the current tile instead of clicking through the clipped edge.
        auto scrollStrip = [&](int from,int direction) {
            auto pt=point("slide"+QString::number(from));
            QTest::mousePress(w, Qt::LeftButton, {}, pt);
            for(int x=10;x<=470;x+=20)
                QTest::mouseMove(w,pt+QPoint(direction*x,0),14);
            QTest::mouseRelease(w, Qt::LeftButton, {}, pt+QPoint(direction*470,0));
            QTest::qWait(750);
            qInfo()<<"storyboard scroll from" <<from<<pt<<point("slide"+QString::number(from));
        };
        for (int i = 0; i < 10; i++) {
            if(i==7)scrollStrip(6,-1);
            const auto name="slide"+QString::number(i);
            auto strip=lookup(w->contentItem(),"storyStrip");
            if(!strip || !lookup(w->contentItem(),name) || !strip->contains(strip->mapFromScene(point(name))))
                return fail("storyboard scroll");

            click("slide" + QString::number(i));
            if (db.project["current"].toInt() != i || db.project["slides"].toList().size()!=10)
                return fail("ribbon");
            QString str = i ? QString("Маршрут %1").arg(i + 1) : title;
            paste("caption", str);
            if (current()["text"] != str)
                return fail("caption");
            db.saveSlide(false);
        }
        auto pt9=point("slide9");
        auto bar=lookup(w->contentItem(),"storyStrip");
        if(!bar || !bar->contains(bar->mapFromScene(pt9)))
            return fail("storyboard lost position after edit");
        QWheelEvent ret(pt9,w->mapToGlobal(pt9),QPoint(),QPoint(0,1200),Qt::NoButton,{},Qt::NoScrollPhase,false);
        QCoreApplication::sendEvent(w,&ret);
        QTest::qWait(400);
        if(!bar->contains(bar->mapFromScene(point("slide0"))))return fail("wheel back to start");
        qInfo()<<"PASS storyboard drag scroll, active slide after editing, wheel to start";
        click("slide0");
        if (current()["text"] != title)
            return fail("first layer");
        db.apply({{"color", "#781934"}, {"size", 82}, {"italic", true}});
        auto before = current();
        for (int i = 0; i < 36; i++) {
            auto pt = point("bg" + QString::number(i % 6));
            if (pt.isNull())
                return fail("background control");
            QTest::mouseClick(w, Qt::LeftButton, {}, pt);
            QTest::qWait(12);
            if (current() != before ||
                db.slide()["image"] != db.project["assets"].toList().at(i % 6))
                return fail("background switch");
        }
        click("bg0");
        db.apply({{"italic", false}, {"color", "#391e2c"}});
        auto canvas = lookup(w->contentItem(), "page");
        auto textBounds = db.layerFrame(0);
        auto p = canvas->mapToScene(QPointF(textBounds.center().x()*canvas->width(),
                                            textBounds.center().y()*canvas->height())).toPoint();
        QTest::mousePress(w, Qt::LeftButton, {}, p);
        QTest::mouseMove(w, p + QPoint(2, 20), 40);
        QTest::mouseRelease(w, Qt::LeftButton, {}, p + QPoint(2, 20));
        if (current()["x"].toDouble() != .5 || current()["y"].toDouble() <= .20)
            return fail("snap");
        db.action("saveText");
        QTest::qWait(5000);
        db.action("add");
        db.action("paste", 0);
        if (db.slide()["layers"].toList().size() != 2 ||
            db.slide()["layers"].toList().at(1).toMap()["text"] != title)
            return fail("additional layer");
        db.action("remove");
        db.saveSlide(false);
        shot("Editor");
        click("ocrMode");
        shot("Region");
        click("textMode");
        w->resize(1024, 680);
        shot("Compact");
        w->resize(1240, 780);
        QTest::qWait(300);
        click("slide6");
        db.background(1.65, .18, -.12);
        paste("caption", "Тихий перевал");
        if (db.slide()["zoom"] != 1.65 || db.slide()["dx"] != .18 || db.slide()["dy"] != -.12)
            return fail("text displaced photo");
        db.action("auto");
        db.action("undo");
        if (current()["text"] != "Тихий перевал")
            return fail("auto");
        db.action("texts", 0);
        db.action("assets", 6);
        QTest::qWait(520);
        if (db.dirty())
            return fail("autosave");
        if (!w->close())
            return fail("close");
        qInfo() << "PASS import / 10 edits / 36 switches / snap / autosave / close";
    } else {
        if (db.catalog.size() != 1)
            return fail("catalog");
        shot("Home");
        click("project0");
        if (db.project["current"] != 6 || current()["text"] != "Тихий перевал" ||
            db.slide()["zoom"] != 1.65 || db.slide()["dx"] != .18)
            return fail("reopen");
        shot("Resume");
        db.output(QUrl::fromLocalFile(base + "all"), true);
        wait();
        click("closeExportDone");
        auto results = QDir(base + "all").entryList(QDir::Dirs | QDir::NoDotAndDotDot);
        if (results.size() != 1)
            return fail("export dir");
        auto folder = base + "all/" + results.first() + "/";
        if (QDir(folder).entryList({"*.png"}).size() != 10)
            return fail("export");
        for (int i = 0; i < 10; i++) {
            auto s = db.project["slides"].toList()[i].toMap();
            auto out = QImage(folder + QString("%1.png").arg(i + 1, 3, 10, QChar('0')));
            const auto actual=out.convertToFormat(QImage::Format_ARGB32_Premultiplied);
            const auto expected=Project::render(QImage(paths[i]), s);
            if (out.size() != QSize(1000, 1250))
                return fail("wrong exported size");
            // With scaled ribbon thumbnails in the scene, Qt can use a
            // different glyph antialias cache for this UI-thread reference.
            // Allow small channel variance only at text, never on the background.
            if (actual != expected) {
                QList<QRect> letters;
                for (auto layer : s["layers"].toList())
                    letters << Project::textRect(layer.toMap(), 1.25)
                               .adjusted(-2,-2,2,2).toAlignedRect();
                int differences=0;
                for (int y=0;y<actual.height();++y) {
                    auto got=reinterpret_cast<const QRgb*>(actual.constScanLine(y));
                    auto ref=reinterpret_cast<const QRgb*>(expected.constScanLine(y));
                    for (int x=0;x<actual.width();++x) {
                        if (got[x]==ref[x])
                            continue;
                        const QPoint point(x,y);
                        const auto a=got[x], b=ref[x];
                        if (qAlpha(a)!=qAlpha(b) || qAbs(qRed(a)-qRed(b))>12 ||
                            qAbs(qGreen(a)-qGreen(b))>12 || qAbs(qBlue(a)-qBlue(b))>12 ||
                            std::none_of(letters.begin(),letters.end(),[&](QRect r){return r.contains(point);}))
                            return fail(QString("PNG difference outside glyph tolerance: %1 at %2,%3").arg(i+1).arg(x).arg(y));
                        ++differences;
                    }
                }
                if (differences > actual.width()*actual.height()/50)
                    return fail("difference covers more than 2% of canvas");
                qInfo() << "Glyph edges with bounded AA difference on slide" << i+1 << differences;
            }
        }
        db.output(QUrl::fromLocalFile(base + "single"), false);
        wait();
        click("closeExportDone");
        auto one = QDir(base + "single").entryList(QDir::Dirs | QDir::NoDotAndDotDot);
        if (one.size() != 1 || !QFile::exists(base + "single/" + one.first() + "/007.png"))
            return fail("single export");
        qInfo() << "PASS restart / ordered export / single export";
        const auto initialProject=db.project;
        const auto existing=QDir(db.path).entryList(QDir::AllEntries | QDir::Hidden | QDir::NoDotAndDotDot);
        QFile broken(base+"broken.png");
        if (!broken.open(QIODevice::WriteOnly))
            return fail("broken file fixture");
        broken.write("damaged");
        broken.close();
        click("extra");
        drop({urls[0],QUrl::fromLocalFile(broken.fileName())});
        click("commit");
        wait();
        if (db.project != initialProject ||
            QDir(db.path).entryList(QDir::AllEntries | QDir::Hidden | QDir::NoDotAndDotDot) != existing ||
            !db.notice.contains("Файл повреждён"))
            return fail("failed import should not leave copies");
        if (auto window = w->contentItem())
            QTest::keyClick(w,Qt::Key_Escape);
        // Keep the dialog open on failure; clear the staged input before retry.
        db.reset();
        auto previous = db.project["slides"].toList();
        if (!lookup(w->contentItem(),"drop"))
            click("extra");
        drop({urls[0]});
        click("commit");
        wait();
        if (db.project["importDrafts"].toList().size() != 11 ||
            db.project["slides"].toList() != previous)
            return fail("extra import");
        auto source = db.project["assets"].toList()[0].toMap();
        auto repair = Media::region(db.path, source, QRectF(.25, .9, .5, .08), true);
        QImage a(paths[0]), b(db.path + repair["file"].toString());
        int different = 0;
        if (a.size() != b.size())
            return fail("inpaint");
        for (int y = 0; y < a.height(); y++)
            for (int x = 0; x < a.width(); x++)
                if (a.pixel(x, y) != b.pixel(x, y)) {
                    if (!QRect(250, 1125, 500, 100).contains(x, y))
                        return fail("outside ROI");
                    different++;
                }
        if (!different)
            return fail("unchanged ROI");
        auto regionText = Media::region(db.path, source, QRectF(.15, .83, .70, .16), false);
        if (regionText["words"].toList().isEmpty())
            return fail("region OCR");
        qInfo() << "PASS extra / ROI OCR / inpaint changed inside" << different << "outside 0";
        QImage label(1000, 300, QImage::Format_RGB32);
        label.fill(Qt::white);
        QPainter painter(&label);
        QFont font("DejaVu Sans");
        font.setPixelSize(76);
        painter.setFont(font);
        painter.drawText(label.rect(), Qt::AlignCenter, "ЧАЙНИК HELLO");
        painter.end();
        label.save(base + "ocr.png");
        auto test = Media::ingest({base + "ocr.png"}, base + "ocr/", "", true);
        auto res = test["texts"].toList().value(0).toMap();
        qInfo() << "OCR" << res["text"] << res["words"].toList().size() << test["warning"];
        if (!res["text"].toString().contains("ЧАЙНИК") ||
            !res["text"].toString().contains("HELLO") || res["words"].toList().size() < 2)
            return fail("RU EN");
        QString html =
            "<div class=\"tgme_widget_message_text js-message_text\">Лес<br>Чай &amp; дом</div>";
        for (auto id : {"9", "2", "4"})
            html += QString("<a class=\"tgme_widget_message_photo_wrap grouped_media_wrap\" "
                            "style=\"background-image:url('https://cdn1.cdn-telegram.org/file/"
                            "%1.jpg')\"></a>")
                        .arg(id);
        auto post = Media::parse(html);
        QStringList links = post["urls"].toStringList();
        if (links.size() != 3 || !links[0].endsWith("9.jpg") || !links[1].endsWith("2.jpg") ||
            !links[2].endsWith("4.jpg") || !post["post"].toString().contains("Чай & дом") ||
            !Media::parse("").contains("error") ||
            !Media::postPath("https://t.me/c/12/14").isEmpty())
            return fail("local telegram");
        click("home");
        QString id = db.catalog[0].toMap()["id"].toString();
        db.folder("", "Папка");
        db.metadata(id, "folder", "Папка");
        db.folder("Папка", "Лес");
        db.metadata(id, "done", true);
        if (db.catalog[0].toMap()["folder"] != "Лес" || !db.catalog[0].toMap()["done"].toBool())
            return fail("metadata");
        db.folder("Лес", "");
        db.metadata(id, "done", false);
        click("project0");
        if (db.project["folder"] != "" || db.project["slides"].toList().size() != 10 || db.project["importDrafts"].toList().size() != 11)
            return fail("folder delete");
        qInfo() << "PASS local Telegram parser / empty / private / folders / status";
    }
    for (int i = 0; i < 10; i++)
        if (hashes[i] != digest(paths[i]))
            return fail("source changed");
    qInfo() << "PASS originals SHA-256";
    return 0;
}

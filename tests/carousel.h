#pragma once
#include <QtConcurrent>
#include <QBuffer>
#include <QImageReader>
inline int carouselCheck(QQuickWindow *w, Studio &db, bool again) {
    int width=qEnvironmentVariableIntValue("TG_CAROUSEL");
    w->resize(width,width==1024?680:768);
    QTest::qWait(550);
    qInfo()<<"Qt import shelf + background navigation"<<w->size()<<"restart"<<again;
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
    auto drop=[&](QList<QUrl> files){
        QMimeData data;data.setUrls(files);
        auto pos=center("drop");
        QDragEnterEvent enter(pos, Qt::CopyAction,&data,Qt::LeftButton,{});
        QCoreApplication::sendEvent(w,&enter);
        QDragMoveEvent move(pos, Qt::CopyAction,&data,Qt::LeftButton,{});
        QCoreApplication::sendEvent(w,&move);
        QDropEvent event(pos, Qt::CopyAction,&data,Qt::LeftButton,{});
        QCoreApplication::sendEvent(w,&event);
        QTest::qWait(140);
        check(db.pending.size()==files.size(),"drop local artwork");
    };
    auto exportOne=[&](QString dir){
        if(db.slideDirty()) db.saveSlide(false);
        click("exportAll");QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(160);
        db.output(QUrl::fromLocalFile(local(dir)),false);wait();
        const auto out=QDir(dir).entryList(QDir::Dirs|QDir::NoDotAndDotDot);
        check(out.size()==1 && get("exportDoneCount"),"PNG "+dir);
        click("closeExportDone");
        return dir+"/"+out[0]+"/001.png";
    };
    if(again){
        click("project0");wait();
        QFile state("state.json");
        check(state.open(QIODevice::ReadOnly) && QJsonDocument::fromJson(state.readAll())==QJsonDocument::fromVariant(db.project),"restart matches project");
        return 0;
    }
    qputenv("TG_X","offline");
    qputenv("TG_URL","offline");
    qputenv("TG_ALBUM","offline");
    auto cb=QGuiApplication::clipboard();
    auto read=[&](QString key){return get(key)->property("text").toString();};
    auto paste=[&](QString key,QString text) {
        click(key);cb->setText(text);
        QTest::keyClick(w,Qt::Key_A,Qt::ControlModifier);
        QTest::keyClick(w,Qt::Key_V,Qt::ControlModifier);QTest::qWait(110);
    };
    QString x="https://x.com/demo/status/31";
    cb->setText("https://t.me/TeapotGridFixture/104");
    click("createTop");
    check(read("linkInput").isEmpty(),"no clipboard autofill");
    click("pasteLink");
    check(read("detectedSource")=="Telegram" && cb->text()==read("linkInput"),"Telegram from clipboard");
    cb->setText("https://gallery.example.org/view?item=17");
    click("pasteLink");
    check(read("detectedSource")=="Изображение" && read("linkInput")==cb->text(),"direct from clipboard");
    cb->setText(x);
    click("pasteLink");
    check(read("linkInput")==x && cb->text()==x && get("xWarning") && get("xBadge"),"X pasted, original clipboard and warning");
    cb->clear();click("pasteLink");
    check(read("linkInput")==x && get("importFeedback"),"empty clipboard leaves URL");
    QImage icon(22,22,QImage::Format_RGB32);icon.fill(Qt::red);
    cb->setImage(icon);click("pasteLink");
    check(read("linkInput")==x && cb->image()==icon,"image-only clipboard unchanged");
    click("linkInput");QTest::keyClick(w,Qt::Key_Return);QTest::qWait(130);
    check(get("fetch")->hasActiveFocus() && db.pending.isEmpty() && !QFile::exists("requests.txt") &&
          !QFile::exists("direct.log"),"no request before explicit X confirmation");
    click("fetch");wait();
    QFile requests("requests.txt");
    check(requests.open(QIODevice::ReadOnly) && requests.readAll()=="https://api.fxtwitter.com/status/31\n" && db.pending.isEmpty(),
          "only confirmed X sent to offline provider, refusal stops");
    click("linkInput");QTest::keyClick(w,Qt::Key_A,Qt::ControlModifier);QTest::keyClick(w,Qt::Key_Backspace);
    paste("titleInput","Цвета путешествий");
    const auto dir=local("scenes")+"/";
    samples(dir);
    QList<QUrl> files;
    for (int i=0;i<48;i++){
        const auto n=i%10;
        const auto ext=QStringList{".png",".jpg",".webp"}[n%3];
        auto file=dir+QString("Пейзаж %1").arg(i+1,2,10,QChar('0'))+ext;
        if(i==46){
            QImage wide(1380,520,QImage::Format_RGB32);
            wide.fill(QColor("#d4cdde"));wide.save(file);
        }else if(!QFile::copy(dir+QString::number(n)+ext,file))qFatal("copy");
        files<<QUrl::fromLocalFile(file);
    }
    drop(files);QTest::qWait(480);
    auto grid=get("importGrid");
    auto shelf=get("importShelf");
    auto selected=[&]{return shelf->property("selected").toInt();};
    auto cols=[&]{return grid->property("columns").toInt();};
    int initialCols=cols();
    check(grid->property("contentHeight").toDouble()>grid->height() && initialCols>=4 &&
          !get("queued47") && get("queueThumb0")->property("source").toUrl().scheme()=="image","virtualized grid and thumbnail provider");
    click("queued2");
    check(selected()==2 && read("queueCount")=="Кадр 3 из 48","preview and count");
    auto film=qEnvironmentVariableIsSet("TG_SHELF_FILM") && width==1366;
    QDir().mkpath("frames");
    int frame=0;QTimer movie;
    QObject::connect(&movie,&QTimer::timeout,w,[&]{
        w->grabWindow().save(QString("frames/%1.jpg").arg(++frame,5,10,QChar('0')),"JPEG",95);
    });
    auto pause=[&]{if(film)QTest::qWait(650);};
    if(film)movie.start(66);
    pause();click("queueForward");pause();
    check(selected()==3 && db.pending.at(3).toUrl()==files[2],"selection follows reorder");
    click("queueBack");pause();click("discardQueued1");pause();
    check(selected()==1 && db.pending[1].toUrl()==files[2] && db.pending.size()==47,"removal before selected keeps photo");
    click("queued3");QTest::mouseMove(w,QPoint(width/2,12));pause();
    shot("Gallery");
    const auto cursor=center("importGrid");
    QWheelEvent wheel(cursor,w->mapToGlobal(cursor),QPoint(),QPoint(0,-480),Qt::NoButton,Qt::NoModifier,Qt::NoScrollPhase,false);
    QCoreApplication::sendEvent(w,&wheel);QTest::qWait(540);
    check(grid->property("contentY").toDouble()>0 && w->width()==width,"wheel scrolls inside shelf");
    QTest::keyClick(w,Qt::Key_End);QTest::qWait(280);
    check(selected()==46 && get("queued46"),"End reveals final row");
    pause();movie.stop();
    for(int j=0;j<8;++j){
        QTest::keyClick(w,j%2?Qt::Key_End:Qt::Key_Home);
        QTest::qWait(12);
    }
    QTest::qWait(190);
    click("queueBack");
    QTest::qWait(350);
    auto verifySelection=[&](QString step){
        const auto index=selected();
        auto it=get("queued"+QString::number(index));
        auto thumb=get("queueThumb"+QString::number(index));
        auto preview=get("queuePreview");
        const auto file=db.pending[index].toUrl().toLocalFile();
        if(!it || !thumb || !preview)check(false,"missing selection");
        auto item=it->property("modelData").toMap();
        auto expected=QUrl("image://queue/"+item["key"].toString());
        auto frame=w->grabWindow();
        QImage original(file);
        auto actual=frame.pixelColor(center("queuePreview"));
        auto reference=original.pixelColor(original.width()/2,original.height()/2);
        check(item["name"]==QFileInfo(file).fileName() && preview->property("source").toUrl()==expected &&
              thumb->property("source").toUrl()==expected && thumb->property("status").toInt()==1 &&
              qAbs(actual.red()-reference.red())<15 && qAbs(actual.green()-reference.green())<15 &&
              qAbs(actual.blue()-reference.blue())<15,"name, thumbnail key and preview pixels after "+step);
    };
    check(selected()==45 && db.pending[selected()].toUrl()==files.last(),"rapid scrolling then reorder at end");
    verifySelection("rapid scroll and reorder");
    click("discardQueued45");QTest::qWait(360);
    check(selected()==45 && db.pending.size()==46 && db.pending[selected()].toUrl()==files[46],"remove selection at end");
    verifySelection("deletion");
    db.files({files.last()});QTest::qWait(240);click("queued46");
    w->resize(width==1366?1024:1366,width==1366?680:768);QTest::qWait(330);
    check(cols()!=initialCols && selected()==46 && get("queued46") && get("queuePreview")->property("status").toInt()==1,
          "resize reflows grid, preserves selection");
    w->resize(width,width==1024?680:768);QTest::qWait(270);
    click("ocr");
    const auto order=db.pending;
    click("commit");wait();
    const auto assets=db.project["assets"].toList();
    check(db.project["importDrafts"].toList().size()==47 && slides().isEmpty() && assets.size()==47 && db.project["texts"].toList().isEmpty(),"47 independent backgrounds and no auto-created slides");
    for(int i=0;i<47;i++)if(assets[i].toMap()["name"].toString()!=order[i].toUrl().fileName())check(false,"order mismatch");
    click("saveNewSlide");
    auto current=[&]{return db.project["current"].toInt();};
    auto currentBg=[&](int index){
        auto tile=get("bg"+QString::number(index));
        return img()==assets[index].toMap() && tile && tile->parentItem()->property("inUse").toBool();
    };
    auto beside=[&](QString key){
        auto it=get(key);
        if(!it)return false;
        auto v=get("viewport"),p=get("page");
        auto visible=v->mapRectToScene(v->boundingRect()).intersected(p->mapRectToScene(p->boundingRect()));
        auto bounds=it->mapRectToScene(it->boundingRect());
        return !visible.intersects(bounds) && w->contentItem()->boundingRect().contains(bounds);
    };
    check(!get("previousBackground") && beside("nextBackground") && currentBg(0),"first background has only next");
    click("startText");
    cb->setText("Тихие горы");
    QTest::keyClick(w,Qt::Key_V,Qt::ControlModifier);QTest::qWait(130);
    QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(120);
    drag(at(0),QPoint(3,27));
    auto initial=db.slide();
    const auto other=slides().mid(1);
    if(film)movie.start(66);
    pause();click("nextBackground");pause();
    check(beside("previousBackground") && beside("nextBackground") && currentBg(1) &&
          layers()==initial["layers"].toList() && current()==0 && slides().mid(1)==other,"side arrows, list selection, layers and other slides");
    click("nextBackground");pause();click("previousBackground");QTest::mouseMove(w,QPoint(60,14));pause();
    shot("Browse");
    click("editorUndo");pause();
    check(currentBg(2),"undo arrow updates list");
    click("bg3");pause();
    check(currentBg(3) && get("previousPhoto")->property("source").toUrl().toLocalFile()==db.path+assets[2].toMap()["file"].toString()+".256.png",
          "list selection updates neighbour");
    db.background(1.4,.06,-.07);
    click("viewIn");click("viewIn");pause();
    auto before=db.slide();
    check(beside("nextBackground") && beside("previousBackground"),"zoom controls outside canvas");
    click("nextBackground");pause();movie.stop();
    auto after=db.slide();after["image"]=before["image"];
    check(currentBg(4) && after==before && get("viewport")->property("factor").toDouble()>1.9,"preserve crop, text and view zoom");
    click("editorUndo");
    check(db.slide()==before,"undo restores exact frame");
    click("fit");
    click("editorPreview");
    check(!get("nextBackground") && !get("previousBackground"),"preview hides neighbours");
    auto plain=exportOne("plain");
    QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(140);
    check(get("nextBackground") && get("previousBackground"),"both controls visible for second export");
    auto png=exportOne("arrows");
    check(!hash(plain).isEmpty() && hash(plain)==hash(png),"identical PNG bytes with and without arrows");
    // Compare rasterization on the same worker as export to avoid per-thread
    // font rasterizer variations between the GUI and the worker.
    auto expected=QtConcurrent::run([path=db.path+img()["file"].toString(),slide=db.slide()]{
        return Project::render(QImage(path),slide);
    }).result();
    auto rendered=QImage(png).convertToFormat(QImage::Format_ARGB32_Premultiplied);
    check(!expected.isNull() && rendered.size()==expected.size(),"original output dimensions");
    const auto letters=Project::textRect(layers().first().toMap(),1.25).adjusted(-2,-2,2,2);
    int diffs=0,maxDiff=0,outside=0;
    for(int y=0;y<expected.height();++y)for(int x=0;x<expected.width();++x){
        const auto a=rendered.pixel(x,y),b=expected.pixel(x,y);
        if (a==b)continue;
        ++diffs;
        if(!letters.contains(x,y))++outside;
        maxDiff=std::max({maxDiff,qAbs(qRed(a)-qRed(b)),qAbs(qGreen(a)-qGreen(b)),qAbs(qBlue(a)-qBlue(b)),qAbs(qAlpha(a)-qAlpha(b))});
    }
    qInfo()<<"Pixel differences, max, outside text"<<diffs<<maxDiff<<outside;
    check(!outside && maxDiff<=12 && diffs<expected.width()*expected.height()/50,
          "no external controls, project pixels within existing glyph AA tolerance");
    db.changeBg(45);QTest::qWait(300);
    check(currentBg(45) && beside("nextBackground") && beside("previousBackground"),"wide image and synchronized long list");
    click("nextBackground");
    check(currentBg(46) && !get("nextBackground") && beside("previousBackground") &&
          current()==0 && layers()==initial["layers"].toList() && slides().mid(1)==other,"last background, no wrap");
    click("extra");cb->setText(x);click("pasteLink");
    check(read("linkInput")==x && get("xWarning") && !db.busy.size(),"same paste control in extra import");
    drop(files.mid(0,4));
    check(get("queuePreview") && read("queueCount")=="Кадр 1 из 4","same shelf in extra import");
    for(auto it:get("commit")->parentItem()->childItems())if(it->property("text")=="Отмена"){
        QTest::mouseClick(w,Qt::LeftButton,{},it->mapToScene(it->boundingRect().center()).toPoint());break;
    }
    QTest::qWait(230);
    check(db.flush(),"saved after cancellation");
    QFile state("state.json");state.open(QIODevice::WriteOnly);state.write(QJsonDocument::fromVariant(db.project).toJson());state.close();
    click("home");
    return 0;
}

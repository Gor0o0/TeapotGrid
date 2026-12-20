#pragma once
#include <QtConcurrent>
#include <QBuffer>
#include <QImageReader>
inline int panelsCheck(QQuickWindow *w, Studio &db, bool again) {
    int width=qEnvironmentVariableIntValue("TG_PANELS");
    w->resize(width,width==1024?680:768);
    QTest::qWait(550);
    qInfo()<<"Qt editor layout + A/B/C"<<w->size()<<"restart"<<again;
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
    auto exportAll=[&](QString dir){
        click("exportAll");QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(160);
        db.output(QUrl::fromLocalFile(local(dir)),true);wait();
        const auto out=QDir(dir).entryList(QDir::Dirs|QDir::NoDotAndDotDot);
        check(out.size()==1 && get("exportDoneCount"),"PNG "+dir);
        click("closeExportDone");
        return dir+"/"+out[0]+"/";
    };
    if(again){
        click("project0");wait();
        QFile state("state.json");
        check(state.open(QIODevice::ReadOnly) && QJsonDocument::fromJson(state.readAll())==QJsonDocument::fromVariant(db.project),"restart matches project");
        return 0;
    }
    auto key=[&](Qt::Key k,Qt::KeyboardModifiers mods=Qt::NoModifier){
        QTest::keyClick(w,k,mods);QTest::qWait(240);
    };
    auto paste=[&](QString field,QString value){
        click(field);QGuiApplication::clipboard()->setText(value);
        QTest::keyClick(w,Qt::Key_A,Qt::ControlModifier);
        QTest::keyClick(w,Qt::Key_V,Qt::ControlModifier);
        QTest::qWait(85);
    };
    auto layout=[&](){
        return 4*int(get("materialsPane")!=nullptr)+2*int(get("toolsPane")!=nullptr)+int(get("storyboard")!=nullptr);
    };
    auto current=[&](){return db.project["current"].toInt();};
    auto viewZoom=[&](){return get("viewport")->property("factor").toDouble();};
    auto clickAndWait=[&](QString name){click(name);QTest::qWait(165);};
    auto portrait=[&](QString name){
        QTest::mouseMove(w,QPoint(77,3));
        QTest::qWait(240);shot(name);
    };
    const auto dir=local("art")+"/";
    samples(dir);
    QList<QUrl> photos;
    for(auto f:{"0.png","1.jpg","2.webp"})photos<<QUrl::fromLocalFile(dir+f);
    click("createTop");paste("titleInput","Открытки с перевала");
    drop(photos);click("ocr");click("commit");wait();
    for(int draft=0; draft<3; ++draft){ db.action("useImportDraft",draft); db.saveSlide(true); }
    wait();
    check(layout()==7 && slides().size()==3,"A/B/C and three open panels");
    const QStringList titles={"A  ·  Рассвет","B  ·  Перевал","C  ·  Сумерки"};
    for(int i=0;i<3;++i){
        click("slide"+QString::number(i));paste("caption",titles[i]);
        db.saveSlide(false);
        key(Qt::Key_Escape);
    }
    click("slide1");wait();
    auto abc=slides();auto b=db.slide();auto marked=layers();
    check(marked.first().toMap()["text"]==titles[1],"B manually edited");
    bool film=qEnvironmentVariableIsSet("TG_PANEL_FILM") && width==1366;
    QDir().mkpath("frames");
    int serial=0;
    QTimer recorder;
    QObject::connect(&recorder,&QTimer::timeout,w,[&]{
        w->grabWindow().save(QString("frames/%1.jpg").arg(++serial,5,10,QChar('0')),"JPEG",95);
    });
    auto hold=[&]{if(film)QTest::qWait(490);};
    if(film)recorder.start(55);
    check(get("slidesTitle") && get("slidesTitle")->property("text").toString()=="Слайды","visible slide panel title");
    portrait("Studio");
    click("nextBackground");hold();
    check(current()==1 && layers()==marked && img()==abc[2].toMap()["image"].toMap() &&
          slides().first()==abc.first() && slides().last()==abc.last(),"B arrow changes only B background");
    click("bg0");hold();
    check(current()==1 && layers()==marked && img()==abc[0].toMap()["image"].toMap() &&
          slides().first()==abc.first() && slides().last()==abc.last(),"B materials list leaves A/B/C intact");
    click("editorUndo");click("editorUndo");hold();
    check(slides()==abc,"undo both switches");
    auto initial=db.project;initial.remove("modified");
    const auto standard=get("page")->height();
    clickAndWait("leftSwitch");hold();
    check(layout()==7 && get("leftSwitch")->property("panelMode").toInt()==1,"left drawer reaches compact before closed");
    clickAndWait("leftSwitch");hold();
    check(layout()==3 && get("leftSwitch")->property("panelMode").toInt()==0,"left drawer closed, handle remains");
    clickAndWait("rightSwitch");hold();
    check(layout()==3 && get("rightSwitch")->property("panelMode").toInt()==1,"right drawer compact before closed");
    clickAndWait("rightSwitch");hold();
    check(layout()==1 && get("rightSwitch")->property("panelMode").toInt()==0,"right drawer closed, handle remains");
    clickAndWait("bottomSwitch");hold();
    check(layout()==1 && get("bottomSwitch")->property("panelMode").toInt()==1 &&
          get("saveNewSlide") && get("overwriteSlide") && !get("slidesTitle"),
          "compact slides keep explicit save controls, hide secondary metadata");
    clickAndWait("bottomSwitch");hold();
    check(layout()==0 && get("page")->height()>standard && get("bottomSwitch"),"storyboard independently closed");
    key(Qt::Key_1,Qt::ControlModifier);hold();
    key(Qt::Key_3,Qt::ControlModifier);hold();
    check(layout()==5,"keyboard layout restored except inspector");
    key(Qt::Key_F6);
    check(layout()==7 && get("caption")->hasActiveFocus(),"F6 opens closed inspector and focuses input");
    key(Qt::Key_Escape);
    clickAndWait("stealthSwitch");
    check(layout()==0 && get("page")->height()>standard && get("nextBackground") &&
          !get("leftSwitch") && !get("rightSwitch") && !get("bottomSwitch"),
          "stealth keeps editable page, removes all panels and grips");
    portrait("Stealth");
    key(Qt::Key_F8);
    check(!get("stealthSwitch") && !get("nextBackground"),"F8 is a different clean preview");
    key(Qt::Key_Escape);
    check(layout()==0 && get("stealthSwitch"),"preview returns to stealth");
    key(Qt::Key_F9);
    check(layout()==7 && qAbs(get("page")->height()-standard)<.1,"F9 restores all panes and canvas bounds");
    recorder.stop();
    clickAndWait("leftSwitch");clickAndWait("leftSwitch");click("viewIn");click("viewIn");click("hand");
    auto oldZoom=viewZoom();
    key(Qt::Key_F9);
    auto page=get("page");
    const auto start=page->position();
    drag(center("viewport"),QPoint(-32,-54));
    check(layout()==0 && viewZoom()==oldZoom && page->position()!=start,"stealth preserves 196% zoom and pan gesture");
    key(Qt::Key_F9);
    check(layout()==3 && viewZoom()==oldZoom,"return to custom two-panel layout with zoom intact");
    click("fit");
    clickAndWait("leftSwitch");
    auto unchanged=db.project;unchanged.remove("modified");
    check(unchanged==initial,"no project mutation by panels, focus, preview or zoom");
    key(Qt::Key_F9);
    drag(at(0),QPoint(10,35));
    check(layers()!=marked,"drag text in stealth");
    key(Qt::Key_Z,Qt::ControlModifier);
    key(Qt::Key_F9);
    check(slides()==abc && current()==1,"undo stealth edit preserves original order");
    for(int size:{1000,1024,1366,1600,width}){
        w->resize(size,size==1000?660:size==1024?680:size==1600?900:768);
        QTest::qWait(250);
        for(auto k:{"leftSwitch","rightSwitch","bottomSwitch","stealthSwitch","editorPreview","exportAll","saveNewSlide","slide2"}){
            auto p=center(k);
            if(!w->contentItem()->boundingRect().contains(p))check(false,QString("offscreen ")+k);
        }
    }
    check(layout()==7 && get("page")->height()>=standard-.1,"responsive 1000x660 through 1600x900");
    if(film)recorder.start(55);
    hold();
    const int pitch=center("slide1").x()-center("slide0").x();
    auto grip=center("ribbonHandle2");
    QTest::mousePress(w,Qt::LeftButton,{},grip);
    for(int dx=10;dx<=2*pitch;dx+=6)QTest::mouseMove(w,grip-QPoint(dx,0),30);
    QTest::mouseRelease(w,Qt::LeftButton,{},grip-QPoint(2*pitch,0));
    QTest::qWait(360);hold();
    recorder.stop();
    check(slides()==List{abc[2],abc[0],abc[1]} && current()==2,"drag C in front of A yields C/A/B");
    auto out=exportAll("cab");
    for(int i=0;i<3;++i){
        auto s=abc[(i+2)%3].toMap();
        auto raw=QImage(db.path+s["image"].toMap()["file"].toString());
        auto actual=QImage(out+QString("00%1.png").arg(i+1)).convertToFormat(QImage::Format_RGB32);
        auto expected=Project::render(raw,s).convertToFormat(QImage::Format_RGB32);
        check(!expected.isNull() && actual.size()==expected.size(),"PNG dimensions "+QString::number(i+1));
        auto rect=Project::textRect(s["layers"].toList().first().toMap(),1.25).adjusted(-2,-2,2,2);
        int diff=0;
        for(int y=0;y<actual.height();++y)for(int x=0;x<actual.width();++x){
            const auto a=actual.pixel(x,y),b=expected.pixel(x,y);
            if(a==b)continue;
            if(!rect.contains(x,y) || qAbs(qRed(a)-qRed(b))>12 || qAbs(qBlue(a)-qBlue(b))>12 ||
               qAbs(qGreen(a)-qGreen(b))>12)check(false,"PNG mismatch");
            ++diff;
        }
        check(diff<25000,"export matches "+titles[(i+2)%3]);
    }
    check(db.flush(),"saved CAB");
    QFile file("state.json");file.open(QIODevice::WriteOnly);file.write(QJsonDocument::fromVariant(db.project).toJson());file.close();
    click("home");return 0;
}

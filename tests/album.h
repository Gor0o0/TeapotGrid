#pragma once
#include <QImageReader>
#include <QJsonDocument>

// A private synthetic landscape series. Different pixels and words allow both order
// and per-image provenance to be checked after real Tesseract and disk round trips.
inline bool albumArt(QString path, int i, QString word) {
    const QStringList sky{"#c5e3d9","#c6ddf2","#ffe1b0","#f2d7df"};
    const QStringList hill{"#448878","#547ca6","#db7955","#a96088"};
    const QStringList ridge{"#1f5148","#293c63","#88404c","#512b54"};
    QImage img(1000,1250,QImage::Format_RGB32);
    img.fill(QColor(sky.at(i)));
    QPainter p(&img);
    p.setRenderHint(QPainter::Antialiasing);
    p.setPen(Qt::NoPen);
    p.setBrush(QColor("#fff6d6"));
    p.drawEllipse(QPoint(280+150*i,540),146,146);
    p.setBrush(QColor(hill.at(i)));
    p.drawPolygon(QPolygon{{0,550},{240,760},{470,610},{640,750},{860,530},{1000,645},{1000,1000},{0,1000}});
    p.setBrush(QColor(ridge.at(i)));
    p.drawPolygon(QPolygon{{0,720},{180,670},{580,860},{1000,690},{1000,1000},{0,1000}});
    p.fillRect(0,965,1000,285,QColor("#fff9eb"));
    QFont font("DejaVu Sans");
    font.setBold(true);
    font.setPixelSize(110);
    p.setFont(font);
    p.setPen(QColor("#28172b"));
    p.drawText(QRect(0,965,1000,285),Qt::AlignCenter,word);
    p.end();
    return img.save(path,"JPEG",96);
}
inline int albumCheck(QQuickWindow *w, Studio &db, bool again) {
    const int width=qEnvironmentVariableIntValue("TG_ALBUM");
    if (width!=1366 && width!=1024) return 2;
    w->resize(width,width==1366?768:680);
    QTest::qWait(500);
    qInfo()<<"OFFLINE synthetic HTML, QPainter JPEG, local Tesseract"<<w->size()
           <<(again?"restart":"import");
    auto get=[&](QString name){return lookup(w->contentItem(), name);};
    auto check=[&](bool ok,QString message){
        if(!ok) {
            qCritical()<<"FAIL"<<message<<db.notice;
            w->grabWindow().save("failure.png");
            exit(1);
        }
        qInfo().noquote()<<"PASS"<<message;
    };
    auto click=[&](QString name){
        auto it=get(name);
        if(!it || !it->isEnabled()) check(false,"missing or disabled "+name);
        auto pos=it->mapToScene(it->boundingRect().center()).toPoint();
        if(!w->contentItem()->boundingRect().contains(pos))check(false,"offscreen "+name);
        QTest::mouseClick(w,Qt::LeftButton,{},pos);
        QTest::qWait(120);
    };
    auto paste=[&](QString name,QString value){
        click(name);
        QGuiApplication::clipboard()->setText(value);
        QTest::keyClick(w,Qt::Key_A,Qt::ControlModifier);
        QTest::keyClick(w,Qt::Key_V,Qt::ControlModifier);
        QTest::qWait(80);
    };
    auto settle=[&](){
        QElapsedTimer t;t.start();
        while(!db.busy.isEmpty() && t.elapsed()<120000) QTest::qWait(25);
        if(!db.busy.isEmpty())check(false,"job timed out");
        QTest::qWait(300);
    };
    auto shot=[&](QString name){
        QTest::qWait(220);
        if(!w->grabWindow().save(name+".png"))check(false,"screenshot "+name);
    };
    auto hash=[](QString path){
        QFile f(path);
        if(!f.open(QIODevice::ReadOnly))return QByteArray();
        return QCryptographicHash::hash(f.readAll(),QCryptographicHash::Sha256);
    };
    auto assets=[&](){return db.project["assets"].toList();};
    auto texts=[&](){return db.project["texts"].toList();};
    auto slides=[&](){return db.project["importDrafts"].toList();};
    auto layers=[&](){return db.slide()["layers"].toList();};
    auto fetch=[&](int n){
        paste("linkInput",QString("https://t.me/TeapotGridFixture/%1").arg(n));
        click("fetch");settle();
    };
    const QString caption="Смена сезонов\nЛес & озёра";
    const QString edited="Между сезонами";
    const QStringList words{"FOREST","ЯНВАРЬ","SUMMER","RIVER"};
    const QStringList names{"9.jpg","2.jpg","4.jpg","7.jpg"};
    auto original=[&](int n){return QDir::current().absoluteFilePath("album-art/"+names[n]);};
    auto sources=[&](int count){
        check(assets().size()==count && slides().size()==count &&
              texts().size()==(count==3?4:6),"asset, slide and draft totals");
        check(texts()[0].toMap()["source"]=="Telegram" && texts()[0].toMap()["text"]==caption &&
              !texts()[0].toMap().contains("file"),"standalone decoded caption with line break");
        if(count==4)check(texts()[4].toMap()["source"]=="Telegram" && texts()[4].toMap()["text"]=="Новая серия","second caption is independent");
        for(int i=0;i<count;i++){
            const auto a=assets()[i].toMap();
            const auto draft=texts()[i==3?5:i+1].toMap();
            const auto digest=hash(original(i));
            check(!digest.isEmpty() && hash(db.path+a["file"].toString())==digest,
                  "ordered original "+names[i]);
            const auto boxes=a["words"].toList();
            qInfo()<<draft["source"].toString()<<draft["text"].toString()<<boxes.size()<<"boxes";
            // Tesseract may see decorative shapes as extra words. Check the actual
            // headline, its coordinates and the absence of any other photo's headline.
            const auto raw=draft["text"].toString();
            bool ownBox=false, mixed=false;
            for(const auto &word:boxes){
                auto box=word.toMap();
                if(box["text"]==words[i] && box["y"].toInt()>=965 &&
                   box["w"].toInt()>0 && box["h"].toInt()>0 &&
                   box["x"].toInt()+box["w"].toInt()<=1000 &&
                   box["y"].toInt()+box["h"].toInt()<=1250)ownBox=true;
            }
            for(const auto &other:words)if(other!=words[i] && raw.contains(other)) mixed=true;
            if(raw!=words[i])qInfo()<<"OCR REVIEW: additional or unexpected text"<<raw;
            check(draft["source"].toString().startsWith("OCR") && raw.contains(words[i]) &&
                  draft["file"]==a["file"] && draft["words"]==a["words"] && ownBox && !mixed,
                  "OCR text and coordinates "+words[i]);
        }
    };
    if (!again) {
        check(db.catalog.isEmpty() && QDir().mkpath("album-art"),"new isolated catalog");
        for (int i=0;i<4;++i) if (!albumArt(original(i),i,words[i])) check(false,"generate JPEG");
        click("createTop");
        paste("titleInput","Письма о сезонах");
        fetch(104);
        check(get("importFeedback") && db.pending.isEmpty() && db.post.isEmpty() &&
              !get("commit")->isEnabled() && db.notice.contains("пуст"),"empty post rejected");
        fetch(103);
        check(get("importFeedback") && db.pending.isEmpty() && db.post.isEmpty() &&
              !get("commit")->isEnabled() && db.notice.contains("Тестовый ответ"),
              "failed second photo leaves no staged fragment or caption");
        fetch(101);
        check(db.pending.size()==3 && db.post==caption && get("ocr")->property("checked").toBool(),
              "queue shows three images, caption, OCR enabled");
        for(int i=0;i<3;++i)
            check(hash(db.pending[i].toUrl().toLocalFile())==hash(original(i)),"queue position "+QString::number(i+1));
        shot("AlbumQueue");
        click("commit");settle();sources(3);
        for(int i=0;i<3;i++)
            check(slides()[i].toMap()["image"]==assets()[i],"original slide order "+names[i]);
        click("textMaterials");click("draftReplace0");
        check(layers()[0].toMap()["text"]==caption,"caption applied to editable layer");
        paste("caption",edited);
        click("draftAdd1");
        check(layers().size()==2 && layers()[0].toMap()["text"]==edited &&
              layers()[1].toMap()["text"]==words[0] && texts()[0].toMap()["text"]==caption,
              "edited caption and independent first OCR layer");
        auto composition=layers();
        click("backgroundMaterials");click("bg2");
        check(db.slide()["image"]==assets()[2] && layers()==composition,"first OCR text on third background");
        click("textMaterials");shot("AlbumEditor");
        const auto priorSlides=slides(), priorTexts=texts(), priorAssets=assets();
        const auto priorPath=db.path;
        const int selected=db.selected;
        click("extra");fetch(102);
        check(db.pending.size()==1 && db.post=="Новая серия" && hash(db.pending[0].toUrl().toLocalFile())==hash(original(3)),
              "extra import stages only its own post");
        click("commit");settle();sources(4);
        check(db.path==priorPath && db.project["current"]==-1 && db.selected==selected &&
              slides().mid(0,3)==priorSlides && texts().mid(0,4)==priorTexts &&
              assets().mid(0,3)==priorAssets && slides()[3].toMap()["image"]==assets()[3],
              "append preserves original slides, layers, current selection and materials");
        click("backgroundMaterials");click("bg3");
        check(layers()==composition && db.slide()["image"]==assets()[3],"first post text on second post background");
        click("textMaterials");shot("AlbumExtra");
        QTest::qWait(600);
        check(!db.dirty(),"autosave settled");
        QFile snapshot("state.json");
        auto bytes=QJsonDocument::fromVariant(db.project).toJson();
        check(snapshot.open(QIODevice::WriteOnly) && snapshot.write(bytes)==bytes.size(),"snapshot for separate process");
        snapshot.close();
        check(w->close(),"close through real application window");
        return 0;
    }
    check(db.catalog.size()==1,"restart sees one project");
    click("project0");settle();
    QFile snapshot("state.json");
    check(snapshot.open(QIODevice::ReadOnly) && QJsonDocument::fromJson(snapshot.readAll())==
          QJsonDocument::fromVariant(db.project),"full project matches after process restart");
    sources(4);
    check(layers().size()==2 && layers()[0].toMap()["text"]==edited &&
          layers()[1].toMap()["text"]==words[0] && db.slide()["image"]==assets()[3],
          "edited layer, OCR and cross-import background reopened");
    click("exportAll");
    check(get("exportSummary") && get("exportSummary")->property("text").toString().contains("4"),"export summary includes four slides");
    QTest::keyClick(w,Qt::Key_Escape);QTest::qWait(200);
    const auto output=QDir::current().absoluteFilePath("album-export");
    db.output(QUrl::fromLocalFile(output),true);settle();
    auto dirs=QDir(output).entryList(QDir::Dirs|QDir::NoDotAndDotDot);
    check(get("exportDoneCount") && dirs.size()==1,"export completed");
    QDir folder(output+"/"+dirs.first());
    check(folder.entryList({"*.png"}).size()==4,"four PNG files");
    for(int i=0;i<4;i++){
        const QString file=QString("%1.png").arg(i+1,3,10,QChar('0'));
        const QImage result(folder.filePath(file));
        const QImage source(original(i==0?3:i));
        check(result.size()==QSize(1000,1250) && result.pixel(20,20)==source.pixel(20,20) &&
              result.pixel(20,940)==source.pixel(20,940),"ordered background and dimensions "+file);
        if(!i){
            auto differs=[&](int y){
                int changes=0;
                for(int r=y-55;r<y+55;r++)
                    for(int x=65;x<935;x++)changes+=result.pixel(x,r)!=source.pixel(x,r);
                return changes>1000;
            };
            check(differs(250) && differs(625),"both rendered text bands differ from original");
        }
    }
    click("closeExportDone");
    qInfo()<<"PASS synthetic offline album and real local OCR; no live Telegram request";
    return 0;
}


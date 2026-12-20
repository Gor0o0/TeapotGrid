#pragma once
#include <QWheelEvent>
inline int menuCheck(QQuickWindow *w, Studio &db) {
    const QString mode = qEnvironmentVariable("TG_MENU_CASE");
    w->resize(1366, 768);
    auto wait = [](int ms = 420) { QTest::qWait(ms); };
    auto move = [&](int x, int y) { QTest::mouseMove(w, {x, y}); };
    move(1070, 448);
    wait();
    auto shot = [&](QString n) { w->grabWindow().save(n + ".png"); };
    auto get = [&](QString s) { return lookup(w->contentItem(), s); };
    auto check = [&](bool ok, QString s) {
        if (!ok) {
            shot("failure");
            qCritical() << "FAIL" << s;
            exit(1);
        }
        qInfo() << "PASS" << s;
    };
    auto prop = [&](const char *s) {
        auto it = get("catalogHome");
        return it ? it->property(s) : QVariant();
    };
    auto click = [&](QString s) {
        if (QStringList{"toLibrary", "toSettings", "toAuthor", "toExit", "newProject"}.contains(s)) {
            move(65, w->height() / 2);
            wait();
        }
        auto it = get(s);
        if (!it)
            check(false, s);
        QTest::mouseClick(w, Qt::LeftButton, {},
                          it->mapToScene(it->boundingRect().center()).toPoint());
        wait(180);
    };
    auto paste = [&](QString s, QString value) {
        click(s);
        QGuiApplication::clipboard()->setText(value);
        QTest::keyClick(w, Qt::Key_A, Qt::ControlModifier);
        QTest::keyClick(w, Qt::Key_V, Qt::ControlModifier);
        wait(70);
    };
    auto scroll = [&](QPoint pos, int delta) {
        QWheelEvent event(pos, w->mapToGlobal(pos), QPoint(), QPoint(0, delta), Qt::NoButton,
                          Qt::NoModifier, Qt::NoScrollPhase, false);
        QCoreApplication::sendEvent(w, &event);
    };
    if (mode == "keyboard") {
        QTest::keyClick(w, Qt::Key_Up);
        wait();
        check(prop("expanded").toBool() && prop("shown") == 0, "up at launch");
        QTest::keyClick(w, Qt::Key_Return);
        wait();
        check(get("titleInput"), "enter opens import");
        return 0;
    }
    if (mode == "prefs") {
        move(65, 365);
        wait();
        click("toSettings");
        wait();
        check(get("motionSetting")->property("checked").toBool() &&
                  !get("denseSetting")->property("checked").toBool(),
              "initial prefs");
        click("denseSetting");
        click("motionSetting");
        wait(750);
        return 0;
    }
    if (mode == "readPrefs") {
        move(65, 365);
        wait();
        click("toSettings");
        wait();
        check(!get("motionSetting")->property("checked").toBool() &&
                  get("denseSetting")->property("checked").toBool(),
              "restored prefs");
        click("denseSetting");
        click("motionSetting");
        wait(750);
        return 0;
    }
    if (mode == "compat") {
        click("project0");
        wait();
        check(db.project["slides"].toList().size() == 11, "0.9 project");
        click("home");
        wait();
        check(get("catalogHome"), "return");
        return 0;
    }
    if (db.catalog.isEmpty()) {
        shot("Empty");
        click("addFolder");
        paste("folderName", "Новая");
        click("saveFolder");
        check(db.folders.contains("Новая"), "create folder");
        click("editFolder2");
        paste("folderName", "Путешествия");
        click("saveFolder");
        check(db.folders.contains("Путешествия"), "rename");
        db.folder("", "Журнал");
        QStringList names = {
            "Киото весной",           "Вкус лета",    "Северные озёра", "Звук винила",
            "Путеводитель по маякам", "Цвет и форма", "Архитектура",    "Природа"};
        int counts[] = {10, 4, 7, 6, 5, 3, 2, 5};
        QString dir = qEnvironmentVariable("TG_ART");
        for (int i = 0; i < 6; ++i) {
            QImage art(dir + "/" + QString::number(i) + ".svg");
            if (!art.save(QString::number(i) + ".png"))
                check(false, "art");
        }
        for (int i = 7; i >= 0; --i) {
            QList<QUrl> files;
            for (int j = 0; j < counts[i]; ++j)
                files << QUrl::fromLocalFile(
                    QDir::current().absoluteFilePath(QString::number((i + j) % 6) + ".png"));
            db.files(files);
            db.commit(names[i], false);
            while (!db.busy.isEmpty())
                wait(30);
            db.home();
            wait(100);
            check(db.catalog.size() == 8 - i, names[i]);
            auto id = db.catalog.first().toMap()["id"].toString();
            if (i >= 6)
                db.metadata(id, "done", true);
            if (i == 0 || i == 2 || i == 4)
                db.metadata(id, "folder", "Путешествия");
            if (i == 1 || i == 3)
                db.metadata(id, "folder", "Журнал");
        }
    }
    move(1120, 137);
    wait(900);
    if (mode == "folderCursor14") {
        auto box = [&](QString name) {
            auto item=get(name);
            if(!item) check(false,"missing "+name);
            return item->mapRectToScene(QRectF(0,0,item->width(),item->height()));
        };
        auto capture = [&](QString name, QPoint pos) {
            QImage frame=w->grabWindow();
            QPainter p(&frame);
            p.setRenderHint(QPainter::Antialiasing);
            p.setPen(QPen(QColor("#f9d3ca"),2));
            p.setBrush(Qt::NoBrush);
            p.drawEllipse(pos,6,6);
            p.translate(pos);
            p.setPen(QPen(Qt::black,2));p.setBrush(Qt::white);
            p.drawPolygon(QPolygonF{{0,0},{0,23},{6,17},{11,28},{16,26},{11,15},{21,15},{0,0}});
            p.end();
            frame.save(name+".png");
        };
        click("options0");wait(380);
        auto trigger=box("moveAction");
        auto pos1=(trigger.topLeft()+QPointF(15,9)).toPoint();
        auto pos2=(trigger.bottomRight()-QPointF(15,10)).toPoint();
        for (auto pos:{pos1,pos2}) {
            move(pos.x(),pos.y());wait(160);
            auto before=w->grabWindow();
            QTest::mouseClick(w,Qt::LeftButton,{},pos);wait(220);
            auto popup=box("folderBounds");
            qInfo()<<"cursor / popup"<<pos<<popup;
            check((popup.topLeft()-pos).manhattanLength()<2, "popup opens at exact pointer press");
            auto after=w->grabWindow();
            auto difference=[&](qreal x, qreal y){
                auto a=before.pixelColor(qRound(x),qRound(y)), b=after.pixelColor(qRound(x),qRound(y));
                return qAbs(a.red()-b.red())+qAbs(a.green()-b.green())+qAbs(a.blue()-b.blue());
            };
            const int near=difference(popup.left(),popup.top()+70), inner=difference(popup.left()+18,popup.top()+70);
            qInfo()<<"edge and interior color change"<<near<<inner;
            check(near<65 && inner>near+28, "left border fades into the actual underlying UI");
            auto fade=get("folderPaperPattern")->property("sideFade").toDouble();
            auto searchBox=box("folderSearch"), listBox=box("folderResults");
            auto inset=[&](QRectF element) {
                return std::min(element.left()-popup.left(), popup.right()-element.right());
            };
            check(fade==6 && inset(searchBox)>=fade+3 && inset(listBox)>=fade+3,
                  "six-pixel fade leaves three opaque pixels before the controls");
            capture(pos==pos1?"CursorLeft":"CursorRight",pos);
            QTest::keyClick(w,Qt::Key_Escape);wait(190);
        }
        get("moveAction")->forceActiveFocus(Qt::TabFocusReason);
        QTest::keyClick(w,Qt::Key_Return);wait(190);
        auto popup=box("folderBounds");
        check(qAbs(popup.center().x()-trigger.center().x())<2
              && qAbs(popup.top()-trigger.bottom()-5)<2, "keyboard uses the button as the anchor");
        QTest::keyClick(w,Qt::Key_Escape);wait(190);
        return 0;
    }
    if (mode == "cardFilm11") {
        auto cardPoint = [&](const QString &name) {
            auto it=get(name);
            return it->mapToScene(it->boundingRect().center()).toPoint();
        };
        QFile raw("card-film.bgra");
        if(!raw.open(QIODevice::WriteOnly)) return 4;
        const QPoint trigger = cardPoint("options0");
        const QPoint outside(648, 178);
        QPoint cursor = trigger - QPoint(44, 58);
        move(cursor.x(),cursor.y());
        const QPolygonF shape{{0,0},{0,23},{6,17},{11,28},{16,26},{11,15},{21,15},{0,0}};
        QPoint clickPoint; int clickFrame=-40;
        for(int i=0;i<150;++i) {
            auto go=[&](QPoint p){cursor=p;move(p.x(),p.y());};
            auto press=[&](QPoint p){go(p);clickPoint=p;clickFrame=i;QTest::mouseClick(w,Qt::LeftButton,{},p);};
            if(i<14) go(trigger - QPoint(44*(14-i)/14,58*(14-i)/14));
            if(i==17) press(trigger);
            if(i==28) go(cardPoint("cover0"));
            if(i==44) {shot("CardActions11");go(cardPoint("moveAction"));}
            if(i==70) go(cardPoint("renameAction"));
            if(i==93) go(outside);
            if(i==99) press(outside);
            wait(40);
            auto shot=w->grabWindow().convertToFormat(QImage::Format_RGB32);
            QPainter painter(&shot);
            painter.setRenderHint(QPainter::Antialiasing);
            if(i-clickFrame>=0 && i-clickFrame<12) {
                painter.setPen(QPen(QColor(160,34,73,170),2));
                painter.setBrush(Qt::NoBrush);
                painter.drawEllipse(clickPoint, 7+(i-clickFrame), 7+(i-clickFrame));
            }
            painter.translate(cursor);painter.setPen(QPen(Qt::black,2));painter.setBrush(Qt::white);
            painter.drawPolygon(shape);
            painter.end();
            raw.write(reinterpret_cast<const char*>(shot.constBits()),shot.sizeInBytes());
        }
        check(get("options0"),"recording closed card again");
        return 0;
    }
    if (mode == "actions" || mode == "verifyActions" || mode == "denseActions" || mode == "scrollActions") {
        const auto center = [&](QString name) {
            auto item = get(name);
            if (!item) check(false, "missing " + name);
            return item->mapToScene(item->boundingRect().center()).toPoint();
        };
        auto rect = [&](QString name) {
            auto item = get(name);
            if (!item) check(false, "missing " + name);
            return item->mapRectToScene(item->boundingRect());
        };
        auto key = [&](Qt::Key k) {QTest::keyClick(w, k); wait(75);};
        auto first = [&]() {return db.catalog.first().toMap();};
        auto name = QString("Киото на рассвете");
        if (mode == "verifyActions") {
            check(first()["name"] == name && first()["folder"] == "Журнал" && first()["done"].toBool(),
                  "name, folder and completed status survive restart");
            click("finished");wait();click("options0");wait(110);
            check(get("statusButton")->property("text") == "Вернуть", "restore action available");
            click("statusButton");click("drafts");wait();
            check(!first()["done"].toBool() && get("project0")->property("text") == name, "restored draft");
            return 0;
        }
        if (mode == "scrollActions") {
            w->resize(1000,660);wait();
            for (int i=0;i<6;i++){
                db.files({QUrl::fromLocalFile(QDir::current().absoluteFilePath("2.png"))});
                db.commit("Серия " + QString::number(i),false);
                while(!db.busy.isEmpty()) wait(20);
                db.home();wait(80);
            }
            wait(550);click("options0");wait(120);
            auto p=center("renameAction");
            move(p.x(),p.y());wait(180);
            auto grid=get("projectGrid");
            qreal before=grid->property("contentY").toDouble();
            for(int j=0;j<4;j++){scroll(p,-120); wait(70);}
            wait(500);
            check(grid->property("contentY").toDouble() > before+50 && db.project.isEmpty(),
                  "wheel scroll over actions reaches grid without opening a project");
            shot("Scroll");
            for(int j=0;j<6;j++){scroll(p,120); wait(70);}
            wait(680);
            check(qAbs(grid->property("contentY").toDouble() - before)<1, "scroll back to first row");
            if(get("cardActions")) { key(Qt::Key_Escape);wait(); }
            click("options1"); wait(160);
            check(get("renameAction") && get("actionDrawer1")->property("opened").toBool(),
                  "actions usable after scrolling and delegate recreation");
            click("project2");wait();check(!db.project.isEmpty(),"neighbor cover still opens in editor");
            return 0;
        }
        auto inside = [&]() {
            return get("folderBounds") && QRectF(0,0,w->width(),w->height()).contains(rect("folderBounds"));
        };
        auto popupOpen = [&]() {
            check(get("folderSearch") && get("folderSearch")->hasActiveFocus() && inside(), "local popup and immediate search focus");
            wait(140); // Let the card finish sliding before measuring the settled gap.
            auto box=rect("folderBounds"), button=rect("moveAction");
            auto top=rect("folderTopRule"), bottom=rect("folderBottomRule");
            check(top.height()==3 && bottom.height()==3 && top.width()==box.width() &&
                  bottom.width()==box.width() && top.top()==box.top() && bottom.bottom()==box.bottom(),
                  "top and bottom rules span the popup");
            auto geometry=[&](QString name) {
                auto i=get(name);
                if (!i) check(false, "missing " + name);
                return i->mapRectToScene(QRectF(0, 0, i->width(), i->height()));
            };
            auto rule=geometry("folderSearchDivider"), field=geometry("folderSearch"), listBox=geometry("folderResults");
            auto glyph=geometry("folderSearchGlyph");
            qInfo() << "search section" << field << glyph << rule << listBox;
            check(rule.top()>field.bottom() && rule.bottom()<listBox.top() && field.contains(glyph)
                  && get("folderSearch")->property("leftPadding").toReal()>=glyph.width()+12,
                  "styled search glyph and separate list");
            auto img=w->grabWindow();
            auto at=[&](qreal x,qreal y){return img.pixelColor(qFloor(x),qFloor(y));};
            auto y=box.top()+80;
            check(at(box.left()+24,box.top()+1).name()=="#db969c"
                  && at(box.left()+24,box.bottom()-2).name()=="#db969c", "dark rules are visible");
            check(at(box.left()+20,y).red()<130 && at(box.right()-20,y).red()<130,
                  "paper remains dark after the side fades");
            check(get("folderPaperPattern") && get("folderPaperPattern")->property("patternReady").toBool(),
                  "library ornament is visible behind the popup");
            check(get("folderResult0") && (get("folderResults")->property("count").toInt()<2 ||
                    (get("folderRowLine0") && get("folderRowLine0")->height()==1)),
                  "fine rule between rows");
        };
        auto checkThirds = [&]() {
            auto footer=rect("cardActions");
            const auto third=footer.width()/3.;
            int i=0;
            for (QString action:{"renameAction","moveAction","statusButton"}) {
                auto zone=rect(action);
                qInfo() << action << footer << zone << rect(action+"Icon");
                const auto x=footer.left() + (i+.5)*third;
                check(qAbs(zone.width()-third)<.05 && qAbs(zone.center().x()-x)<.05 &&
                      qAbs(rect(action+"Icon").center().x()-x)<.6,"centered full third "+action);
                if(i<2){
                    auto rule=rect("actionDivider"+QString::number(i));
                    check(rule.width()==1 && rule.height()==22 && qAbs(rule.center().x()-zone.right())<=.51 &&
                          rule.bottom()<=rect(action+"Label").top(),"short divider above caption");
                }
                ++i;
            }
            check(!get("actionDivider2") && !get("options0"),"two dividers, no ellipsis");
            qInfo()<<"footer"<<footer<<"third"<<third;
        };
        if(mode == "denseActions") {
            w->resize(1000,660);wait();
            auto p=center("options0");
            QTest::mouseClick(w,Qt::LeftButton,{},p);wait(15);
            auto drawer=get("actionDrawer0");
            check(drawer->property("slide").toReal()==1 && !get("options0"), "instant panel with motion disabled");
            checkThirds();shot("Dense");
            for(QString s:{"renameAction","moveAction","statusButton"})
                check(rect("cardActions").contains(rect(s)), "dense control inside footer " + s);
            auto at=center("moveAction");
            move(at.x(),at.y());wait(15);
            check(get("moveAction")->property("lift").toReal()==1,"instant icon lift with motion disabled");
            click("moveAction");popupOpen();shot("DenseFolder");key(Qt::Key_Escape);
            click("renameAction");shot("DenseName");
            click("cancelAction");key(Qt::Key_Escape);
            check(!get("cardActions") && get("options0") && get("options0")->hasActiveFocus(), "instant close restores focus");
            for(int i=0;i<16;i++)db.folder("",QString("Материалы %1").arg(i));
            wait();
            for(int idx:{3,5}){
                click("options"+QString::number(idx));click("moveAction");popupOpen();
                shot(idx==3 ? "RightEdge" : "BottomEdge");
                auto list=get("folderResults");
                check(list->property("count")==19 && qAbs(list->height()-5*32)<.5
                      && get("pickerScroll") && get("pickerScroll")->isVisible(),
                      "exactly five rows visible and scrollbar for overflow");
                auto pos=center("folderResults");
                if(idx==3) {
                    shot("FiveFolders");
                    scroll(pos,-120);
                    wait(260);
                    check(list->property("contentY").toReal()>0, "wheel scroll moves folder list");
                    auto bar=rect("pickerScroll");
                    QTest::mouseClick(w,Qt::LeftButton,{},QPoint(qRound(bar.center().x()),qFloor(bar.bottom()-4)));
                    wait(340);
                    qInfo() << "scroll position / end" << list->property("contentY") << list->property("atYEnd");
                    auto last=get("folderResult18");
                    check(last && rect("folderResults").contains(rect("folderResult18").center()), "last folder reachable by scrollbar");
                    shot("LastFolders");
                    QTest::mouseClick(w,Qt::LeftButton,{},QPoint(qRound(bar.center().x()),qCeil(bar.top()+4)));
                    wait(300);
                }
                scroll(pos,-120);wait(390);
                check(list->property("contentY").toReal()>0, "scroll inside picker");
                paste("folderSearch","РиАлЫ 15");
                check(inside() && get("folderResults")->property("count")==1, "filtered popup fits at edge");
                key(Qt::Key_Escape);key(Qt::Key_Escape);
            }
            click("options0");click("moveAction");click("folderResult0");wait();
            check(first()["folder"].toString().isEmpty(), "move to no folder");
            return 0;
        }
        check(!first()["done"].toBool(),"draft available after restart");
        auto p=center("options0");
        move(p.x(),p.y());wait(310);
        check(get("options0")->property("hovered").toBool(),"ellipsis hover");
        auto cover=rect("cover0"), other=rect("cover1"), tile=rect("project0");
        shot("BeforePanel");
        QTest::mouseClick(w,Qt::LeftButton,{},p); wait(110);
        auto drawer=get("actionDrawer0");
        check(drawer && drawer->property("slide").toReal() > 0 && drawer->property("slide").toReal() < 1,
              "intermediate slide frame");
        check(get("metadata0")->y()>0 && get("metadata0")->y()<68 &&
              qAbs(get("metadata0")->y()-68-drawer->y())<.1,"continuous metadata slide");
        check(get("options0") && !get("options0")->isEnabled() && get("options0")->parentItem()==get("metadata0"),
              "ellipsis travels with metadata and disables at once");
        shot("Sliding");wait(300);
        check(get("cardActions") && !get("statusButton")->property("text").toString().isEmpty(),"panel open");
        auto panel=rect("cardActions");
        // The moving image is scaled for hover and clipped by its viewport.
        auto mask=get("cover0")->parentItem();
        auto visibleCover=mask->mapRectToScene(mask->boundingRect());
        check(tile.contains(panel) && panel.top() >= visibleCover.bottom()-.5 && !panel.intersects(other) &&
              rect("cover0")==cover && rect("cover1")==other, "unchanged covers and fixed grid; footer contained");
        check(!get("metadata0") && !get("options0"), "metadata and ellipsis hidden");
        checkThirds();
        check(rect("statusButton").contains(p) && get("statusButton")->property("hovered").toBool(),
              "former ellipsis point belongs to third action");
        auto away=center("cover0");
        move(away.x(),away.y());wait(120);move(away.x()+12,away.y()-8);wait(360);
        auto view=w->grabWindow();
        auto sample=view.pixelColor((panel.topLeft()+QPointF(5,5)).toPoint());
        check(sample.name()=="#fffdf9","original paper behind icons");
        for(QString action:{"renameAction","moveAction","statusButton"})
            check(get(action+"Label")->opacity()==0, "no idle label "+action);
        shot("Actions");
        auto icon=rect("renameActionIcon"), hit=rect("renameAction");
        auto h=center("renameAction");move(h.x(),h.y());wait(180);
        check(get("renameAction")->property("hovered").toBool(), "action hover");
        check(get("renameActionLabel")->opacity()==1 && rect("renameActionIcon").y() < icon.y()-6 &&
              rect("renameAction")==hit && get("moveActionLabel")->opacity()==0,"isolated lift and caption");
        move(h.x(),qFloor(hit.bottom())-2);
        for(int n=0;n<8;n++){wait(33);check(get("renameAction")->property("lift").toReal()==1,"stable at bottom of action");}
        shot("Hover");
        click("options1");wait(140);
        check(!get("actionDrawer0")->property("opened").toBool() &&
                 get("actionDrawer1")->property("opened").toBool(), "only one open card");
        QTest::mouseClick(w,Qt::LeftButton,{},QPoint(850,130));wait(300);
        check(!get("cardActions") && get("options1"),"outside tap closes panel");
        click("options0");wait(160);key(Qt::Key_Escape);wait(240);
        check(!get("cardActions") && get("options0") && get("options0")->hasActiveFocus(),"escape restores ellipsis focus");
        key(Qt::Key_Return);wait(220);
        check(get("renameAction")->hasActiveFocus(), "enter opens and focuses first action");
        check(get("renameActionLabel")->opacity()==1,"keyboard reveals caption");
        key(Qt::Key_Tab);wait(170);check(get("moveAction")->hasActiveFocus() && get("moveActionLabel")->opacity()==1,"tab shows move label");
        key(Qt::Key_Backtab);wait(170);
        key(Qt::Key_Return);wait(90);check(get("renameInput"), "enter opens inline title");
        paste("renameInput","Не сохранять"); key(Qt::Key_Escape);wait(240);
        check(!get("cardActions") && first()["name"]=="Киото весной", "escape cancels typed name");
        click("options0");wait(120);click("renameAction");
        paste("renameInput","   ");check(!get("saveAction")->isEnabled(),"blank name disabled");
        paste("renameInput",name);shot("Rename");click("saveAction");wait();
        check(first()["name"] == name,"renamed");
        click("options0");wait(120);click("moveAction");popupOpen();
        check(get("folderResult1")->property("current").toBool() && get("folderResult0")->property("text")=="Без папки", "current and unfiled");
        shot("Move");
        paste("folderSearch","НЕТ ТАКОЙ");
        check(get("noFoldersFound") && inside(),"no results");
        key(Qt::Key_Escape);wait(150);
        check(!get("folderSearch") && get("moveAction") && get("moveAction")->hasActiveFocus() && first()["folder"]=="Путешествия","escape cancels popup only and restores move focus");
        click("moveAction");
        QTest::mouseClick(w,Qt::LeftButton,{},QPoint(850,130));wait(250);
        check(!get("folderSearch") && get("moveAction") && first()["folder"]=="Путешествия","outside cancels popup");
        click("moveAction");popupOpen();
        paste("folderSearch","жУрН");
        check(get("folderResults")->property("count")==1 && get("folderResult0")->property("text")=="Журнал", "case insensitive Cyrillic");
        shot("Search");
        click("folderResult0");wait();
        check(first()["folder"] == "Журнал","click moves project");
        auto oldTrigger=center("options0");
        click("options0");wait(160);
        QTest::mouseClick(w,Qt::LeftButton,{},oldTrigger);wait();
        check(first()["done"].toBool(), "former ellipsis point completes via third action");
        return 0;
    }
    auto rotations = [&]() {
        QList<qreal> values;
        for (const auto name : {"topDrive", "topFollower", "bottomDrive", "bottomFollower", "bottomTip"}) {
            auto disc = get(name);
            if (!disc || disc->property("status").toInt() != 1 || disc->activeFocusOnTab() ||
                disc->acceptedMouseButtons() != Qt::NoButton)
                check(false, "decorative disc " + QString(name));
            values << disc->rotation();
        }
        return values;
    };
    // Use scene geometry, not just QML state flags, to test the actual reveal.
    auto onScreen = [&]() {
        int count = 0;
        for (const auto name : {"topDrive", "topFollower", "bottomDrive", "bottomFollower", "bottomTip"}) {
            auto disc = get(name);
            if (!disc) check(false, "missing disc " + QString(name));
            if (disc->mapRectToScene(disc->boundingRect()).right() > 0)
                ++count;
        }
        return count;
    };
    auto allButtons = [&]() {
        for (const auto name : {"newProject", "toLibrary", "toSettings", "toAuthor", "toExit"}) {
            auto button = get(name);
            if (!button || button->opacity() < .98 || !button->isEnabled() ||
                button->mapRectToScene(button->boundingRect()).left() < 0)
                return false;
        }
        return true;
    };
    auto stage = get("menuDial");
    auto reach = [&]() {return stage->property("reach").toDouble();};
    auto progress = [&]() {return stage->property("cornerReach").toDouble();};
    auto carriage = [&]() {return stage->property("carriage").toDouble();};
    auto right = [&](QString name) {
        auto item = get(name);
        if (!item) check(false, name);
        return item->mapToScene(QPointF(item->width(), item->height()/2)).x();
    };
    auto tips = [&]() {
        auto handle = get("wheelHandle");
        if (!handle) check(false, "handle");
        const auto handleBox = handle->mapRectToScene(handle->boundingRect());
        QList<qreal> ends;
        for (QString name : {"newProject", "toLibrary", "toSettings", "toAuthor", "toExit"}) {
            auto button = get(name);
            auto label = get("caption_" + name);
            if (!button || !label || label->opacity() != 0 || button->opacity() < .8 ||
                (button->isEnabled() && !button->hasActiveFocus())) {
                qWarning() << "unexpected tip state" << name;
                return false;
            }
            const auto box = button->mapRectToScene(button->boundingRect());
            if (box.intersects(handleBox) || box.left() >= 0 || box.right() < 19 ||
                box.right() >= stage->property("railWidth").toReal()) return false;
            ends << right(name);
        }
        qInfo() << "Visible button tips at width" << w->width() << ends;
        return true;
    };
    if (mode == "still") {
        auto initial = rotations();
        auto wheel = get("menuDial");
        check(!wheel->property("animate").toBool(), "motion off on startup");
        check(onScreen() == 0 && reach() == 0 && tips(), "motion off, closed startup with tips");
        for (int pass = 0; pass < 2; ++pass) {
            move(pass ? 915 : 65, 375);
            for (int i = 0; i < 30; ++i) {
                wait(20);
                const bool open = prop("expanded").toBool();
                if (onScreen() != (open ? 5 : 0) || reach() != int(open) || carriage() != int(open) || progress() != int(open))
                    check(false, "partial frame with animation off");
                if (rotations() != initial || wheel->property("arrivalAngle").toDouble() != 0)
                    check(false, "unexpected rotation");
            }
            check(prop("expanded").toBool() != bool(pass), "instant opening or return, five discs stationary");
        }
        return 0;
    }
    shot("Library");
    if (mode == "overlay") {
        auto grid = get("projectGrid");
        auto card = get("project0");
        auto wheel = get("menuDial");
        check(grid && card && wheel, "grid, wheel, and demo catalog exist");
        check(grid->property("columns").toInt() == 4, "four columns at 1366 px");
        const auto initial = card->mapRectToScene(card->boundingRect());
        const int initialPage = prop("shown").toInt();
        const auto collapsed = get("toLibrary")->mapRectToScene(get("toLibrary")->boundingRect());
        check(!prop("expanded").toBool(), "wheel rests off left edge");
        auto wash = get("wheelWallWash");
        check(wash && wash->opacity() == 0, "wall tint hidden at rest");
        const auto start = rotations();
        wait(220);
        check(start == rotations(), "five enamel discs loaded, passive and stationary when closed");
        check(onScreen() == 0, "no part of any small disc is on screen at rest");
        check(tips(), "five genuine button ends, hidden letters, clear handle and rail");
        const auto rimHome = right("enamelRim");
        qreal maxRim = 0, maxButton = 0, maxPose = 0;
        bool tookIn = false, tookOut = false;
        qreal peak = 0;
        QElapsedTimer timeline;
        timeline.start();
        int buttonsAt = -1, firstDiscAt = -1;
        bool sampledLead = false, sampledSlide = false;
        move(63, 371);
        qreal minimumAngle = 0, maximumAngle = 0;
        while (timeline.elapsed() < 570) {
            wait(9);
            const int now = int(timeline.elapsed());
            maxRim = qMax(maxRim, right("enamelRim"));
            maxButton = qMax(maxButton, right("toLibrary"));
            maxPose = qMax(maxPose, carriage());
            if (carriage() > 1.055 && !tookIn) {shot("InSpring");tookIn = true;}
            if (reach() < 0 || reach() > 1 || (onScreen() && qAbs(carriage()-1) > .0001))
                check(false, "unbounded reach or premature corner reveal");
            if (allButtons() && !onScreen() && reach() > .85 && buttonsAt < 0)
                buttonsAt = now;
            if (onScreen() && firstDiscAt < 0) firstDiscAt = now;
            if (onScreen() && (!allButtons() || reach() < .999))
                check(false, "corner appeared before the full main wheel");
            if (firstDiscAt < 0 && buttonsAt >= 0 && !sampledLead && now > buttonsAt + 65) {
                shot("Buttons"); sampledLead = true;
            }
            if (progress() > .48 && progress() < .85 && !sampledSlide) {
                shot("Entering"); sampledSlide = true;
            }
            const qreal angle = wheel->property("arrivalAngle").toDouble();
            peak = qMax(peak, -rotations()[0]);
            minimumAngle = qMin(minimumAngle, angle);
            maximumAngle = qMax(maximumAngle, angle);
        }
        check(minimumAngle < -22 && maximumAngle > 4 &&
              qAbs(wheel->property("arrivalAngle").toDouble()) < .25,
              "wheel sweeps forward, slightly overshoots, then settles");
        qInfo() << "Buttons visible / first small disc / interval (ms)" << buttonsAt
                << firstDiscAt << firstDiscAt - buttonsAt;
        check(buttonsAt > 0 && firstDiscAt - buttonsAt >= 100 && sampledLead,
              "all five buttons visible alone for at least 100 ms");
        check(sampledSlide && onScreen() == 5 && progress() == 1 &&
              get("upperDrive")->x() == 0 && get("lowerDrive")->x() == 0,
              "both assemblies slide in from the left to the original positions");
        qInfo() << "IN overshoot px, rim / button" << maxRim-right("enamelRim")
                << maxButton-right("toLibrary");
        check(tookIn && maxPose > 1.05 && carriage() == 1 &&
              maxRim > right("enamelRim")+10 && maxButton > right("toLibrary")+8,
              "inward spring crosses both final positions and settles");
        const auto finish = rotations();
        check(finish[0] < start[0]-90 && finish[1] > start[1]+120 &&
              finish[2] < start[2]-85 && finish[3] > start[3]+120 && finish[4] < start[4]-180,
              "adjacent discs counter-rotate at different rates");
        check(peak > -finish[0]+3, "drive overshoots before settling");
        wait(180);
        check(finish == rotations(), "five discs stationary when extended");
        check(wash->opacity() > .94 && wash->width() > initial.left() + 200,
              "strong gradient appears from the left over the edge of the library");
        auto bounds = wash->mapRectToScene(wash->boundingRect());
        check(qAbs(bounds.top()) < .1 && qAbs(bounds.bottom() - w->height()) < .1 &&
                  qAbs(bounds.left()) < .1, "gradient touches top, bottom and left edges");
        auto art = get("wheelWallFiligree");
        check(art && art->property("status").toInt() == 1, "overlay filigree asset is ready");
        auto active = get("toLibrary");
        auto extended = active->mapRectToScene(active->boundingRect());
        check(prop("expanded").toBool(), "wheel extends on proximity");
        check(extended.left() > collapsed.left() + 180 && extended.right() > initial.left() + 120,
              "wheel overlaps library by more than 120 px");
        check(card->mapRectToScene(card->boundingRect()) == initial, "grid remains fixed");
        check(prop("shown").toInt() == initialPage, "hover does not switch section");
        shot("Overlay");
        click("toSettings");
        wait();
        check(get("motionSetting") && db.project.isEmpty(), "overlay buttons receive click, not cards");
        move(900, 345);
        bool reversing = false, cornersGoneFirst = false;
        qreal minRim = 1000, minButton = 1000, minPose = 1;
        timeline.restart();
        while (timeline.elapsed() < 860) {
            wait(8);
            minRim = qMin(minRim, right("enamelRim"));
            minButton = qMin(minButton, right("toSettings"));
            minPose = qMin(minPose, carriage());
            if (carriage() < -.043 && !tookOut) {shot("OutSpring");tookOut = true;}
            if (reach() < 0 || reach() > 1 || (onScreen() && qAbs(carriage()-1) > .0001))
                check(false, "small discs still in front when the main carriage moved");
            const auto current = rotations();
            if (onScreen() && reach() < .999) check(false, "main withdrew too early");
            if (!onScreen() && allButtons() && reach() > .83) cornersGoneFirst = true;
            if (current[0] > finish[0]+3 && current[0] < start[0]-3 &&
                current[1] < finish[1] && current[2] > finish[2] && current[3] < finish[3] &&
                current[4] > finish[4])
                reversing = true;
        }
        qInfo() << "OUT overshoot px, rim / button" << rimHome-minRim
                << right("toSettings")-minButton;
        qInfo() << "OUT minimum / final pose / rim offset" << minPose << carriage()
                << right("enamelRim")-rimHome;
        check(tookOut && minPose < -.04 && carriage() == 0 && qAbs(right("enamelRim")-rimHome)<.1 &&
              minRim < rimHome-9 && minButton < right("toSettings")-9 && tips(),
              "outward spring returns to exposed tips after passing the stop");
        check(cornersGoneFirst && !onScreen() && reach() == 0,
              "small wheels disappear before the buttons leave, no residual pixels");
        check(reversing && rotations() == start, "all five reverse and return to original angles");
        check(!prop("expanded").toBool(), "wheel retracts after leaving");
        check(wash->opacity() < .02, "wall tint fades after the pointer leaves");
        get("catalogHome")->forceActiveFocus();
        QTest::keyClick(w, Qt::Key_Escape);
        wait();
        check(get("project0") != nullptr, "keyboard returns to library");
        move(62, 375);
        wait(68);
        move(990, 390);
        bool lateReveal = false;
        for (int i = 0; i < 64; ++i) { wait(10); lateReveal |= onScreen() != 0; }
        check(!lateReveal && reach() == 0, "short hover cancelled without a late appearance");
        move(62, 375);
        wait(560);
        move(990, 390);
        timeline.restart();
        while (progress() > .84 && timeline.elapsed() < 600) wait(5);
        const qreal before = progress();
        move(62, 375);
        check(before > 0 && before < 1 && qAbs(progress() - before) < .02,
              "re-entry during retraction starts at current position");
        wait(540);
        check(onScreen() == 5 && progress() == 1 && rotations() == finish,
              "re-entry settles once in the correct final state");
        move(990, 390);
        wait(750);
        move(62, 375);
        wait(540);
        move(990, 390);
        timeline.restart();
        while (carriage() > .68 && timeline.elapsed() < 750) wait(5);
        const qreal oldPose = carriage(), oldRim = right("enamelRim");
        move(62, 375);
        check(oldPose > .05 && oldPose < .69 && qAbs(carriage()-oldPose) < .01 &&
              qAbs(right("enamelRim")-oldRim) < .2, "main wheel reverses without a position reset");
        wait(570);
        check(carriage() == 1 && progress() == 1, "reversed spring settles fully open");
        move(990, 390);
        wait(800);
        QTest::keyClick(w, Qt::Key_Down);
        wait(560);
        check(onScreen() == 5 && prop("expanded").toBool() && get("motionSetting"), "keyboard opens settings with wheel");
        QTest::keyClick(w, Qt::Key_Escape);
        move(1100, 330);
        wait(760);
        w->resize(1000, 660);
        wait();
        check(get("projectGrid")->property("columns").toInt() == 3, "three readable columns at narrow size");
        check(!onScreen(), "all discs hidden in narrow mode");
        check(tips(), "narrow rest: clear arrow and five button edges, no lettering");
        shot("Narrow");
        move(68, 355);
        wait(560);
        check(onScreen() == 5, "both groups visible in narrow mode");
        shot("NarrowOpen");
        return 0;
    }
    if (mode == "film") {
        QFile stream("frames.bgra");
        if (!stream.open(QIODevice::WriteOnly))
            return 2;
        QElapsedTimer t;
        t.start();
        QPoint cursor(1110, 140);
        const QPolygonF arrow{{0, 0},   {0, 24},  {6, 18},  {11, 29},
                              {16, 27}, {11, 16}, {21, 16}, {0, 0}};
        int late = 0;
        for (int i = 0; i < 240; ++i) {
            qint64 delay = i * 1000 / 60 - t.elapsed();
            if (delay < -17)
                ++late;
            wait(qMax(1, int(delay)));
            auto glide = [&](int frame, int duration, QPoint a, QPoint b) {
                if (i < frame || i > frame + duration)
                    return;
                double f = double(i - frame) / duration;
                f = f * f * (3 - 2 * f);
                cursor = a + (b - a) * f;
                move(cursor.x(), cursor.y());
            };
            glide(15, 39, {1110, 140}, {74, 374});
            glide(92, 18, {74, 374}, {235, 369});
            glide(125, 32, {235, 369}, {945, 357});
            qInfo() << i << t.elapsed() << prop("expanded").toBool() << reach()
                    << allButtons() << onScreen() << progress() << carriage() << right("enamelRim") << right("toLibrary");
            auto frame = w->grabWindow().convertToFormat(QImage::Format_RGB32);
            QPainter ptr(&frame);
            ptr.setRenderHint(QPainter::Antialiasing);
            ptr.translate(cursor);
            ptr.setBrush(Qt::white);
            ptr.setPen(QPen(QColor("#331d27"), 1.7));
            ptr.drawPolygon(arrow);
            ptr.end();
            if (stream.write((const char *)frame.constBits(), frame.sizeInBytes()) !=
                frame.sizeInBytes())
                return 3;
        }
        qInfo() << "capture ms" << t.elapsed() << "late frames" << late;
        stream.close();
        return 0;
    }
    check(!prop("expanded").toBool(), "rest");
    move(65, 365);
    wait();
    shot("Extended");
    check(prop("expanded").toBool(), "expanded");
    move(625, 397);
    wait(140);
    check(prop("expanded").toBool(), "hold");
    wait(530);
    check(!prop("expanded").toBool(), "return");
    move(96, 410);
    wait();
    scroll({96, 410}, -120);
    wait();
    shot("Settings");
    check(get("motionSetting"), "wheel settings");
    click("denseSetting");
    click("motionSetting");
    click("toAuthor");
    wait();
    check(prop("shown") == 3, "author");
    click("toSettings");
    wait();
    click("motionSetting");
    click("denseSetting");
    click("toExit");
    wait();
    check(get("confirmPage") && prop("shown") == 2, "exit confirm over settings");
    click("stayInApp");
    wait();
    check(get("motionSetting") && !get("confirmPage"), "cancel preserves settings");
    click("toLibrary");
    wait();
    check(get("project0"), "library after exit cancel");
    move(1000, 320);
    wait(720);
    get("catalogHome")->forceActiveFocus();
    QTest::keyClick(w, Qt::Key_Up);
    wait();
    shot("Create");
    check(prop("expanded").toBool() && prop("shown") == 0, "keyboard expand");
    QTest::keyClick(w, Qt::Key_Escape);
    wait();
    check(get("project0"), "escape");
    click("folder2");
    wait();
    check(get("project2") && !get("project3"), "filter");
    click("folder0");
    click("options0");
    click("statusButton");
    click("finished");
    wait();
    check(db.catalog.first().toMap()["done"].toBool() && get("project2"), "finish");
    click("options0");
    click("statusButton");
    click("drafts");
    wait();
    check(!db.catalog.first().toMap()["done"].toBool(), "resume");
    click("options0");
    click("moveAction");
    QTest::keyClick(w, Qt::Key_Down);
    QTest::keyClick(w, Qt::Key_Return);
    wait();
    check(db.catalog.first().toMap()["folder"] == "Журнал", "move project");
    click("editFolder3");
    click("deleteFolder");
    wait();
    check(db.catalog.size() == 8 && db.catalog.first().toMap()["folder"] == "",
          "delete folder keep projects");
    db.folder("", "Журнал");
    for (auto i : {0, 1, 3})
        db.metadata(db.catalog[i].toMap()["id"].toString(), "folder", i ? "Журнал" : "Путешествия");
    w->resize(1000, 660);
    move(720, 89);
    wait(750);
    shot("Min");
    click("project0");
    wait();
    check(db.project["slides"].toList().size() == 10, "open");
    click("home");
    wait();
    check(get("catalogHome"), "back to menu");
    click("createTop");
    wait();
    check(get("titleInput"), "new project dialog");
    return 0;
}






#pragma once
inline int projectTransitionCheck(QQuickWindow *w, Studio &db) {
    auto wait=[](int ms=140){QTest::qWait(ms);};
    auto get=[&](const char *id){return lookup(w->contentItem(),QString::fromLatin1(id));};
    auto expect=[&](bool ok,const char *label) {
        if (!ok) {
            qCritical().noquote()<<"FAIL"<<label;
            w->grabWindow().save("Project-Turn-Failure.png");
            exit(1);
        }
        qInfo().noquote()<<"PASS"<<label;
    };
    auto until=[&](auto condition, int limit=5000) {
        QElapsedTimer time; time.start();
        while(!condition() && time.elapsed()<limit) wait(15);
        return condition();
    };
    auto click=[&](const char *id, bool hover=false) {
        auto *item=get(id);
        expect(item && item->isEnabled(),id);
        const auto at=item->mapToScene(item->boundingRect().center()).toPoint();
        if (hover) { QTest::mouseMove(w,at); wait(185); }
        QTest::mouseClick(w,Qt::LeftButton,{},at);
    };
    auto arm=[&](QString label){
        const auto url=QUrl::fromLocalFile(QDir::current().absoluteFilePath("carte.png"));
        db.files({url});db.commit(label,false,false);
        expect(until([&]{return !db.path.isEmpty() && db.busy.isEmpty();}),"fixture project created");
        db.home();wait();
    };
    w->resize(1240,780);w->requestActivate();wait(350);
    QImage background(500,500,QImage::Format_RGB32);
    QPainter painter(&background);
    QLinearGradient colors(0,0,500,500);
    colors.setColorAt(0,QColor("#d49cae"));
    colors.setColorAt(1,QColor("#452248"));
    painter.fillRect(background.rect(),colors);
    painter.setRenderHint(QPainter::Antialiasing);
    painter.setPen(Qt::NoPen);painter.setBrush(QColor("#fae2ad"));painter.drawEllipse(311,65,112,112);
    painter.setBrush(QColor("#804969"));painter.drawPolygon(QPolygon({{0,500},{0,340},{155,175},{291,315},{368,216},{500,326},{500,500}}));
    painter.setBrush(QColor("#49233d"));painter.drawPolygon(QPolygon({{0,500},{0,410},{173,293},{282,393},{423,277},{500,342},{500,500}}));
    painter.end();
    background.save("carte.png");
    arm("Чай после заката");
    int frame=0;
    const bool capture=qEnvironmentVariableIsSet("TG_PROJECT_TURN_RECORD");
    QDir().mkpath("recording");
    auto render=[&]{
        if (capture) w->grabWindow().scaledToWidth(1000,Qt::SmoothTransformation)
            .save(QString("recording/%1.jpg").arg(frame++,4,10,QChar('0')),"JPG",92);
    };
    auto frames=[&](int count){ for(int n=0;n<count;++n){render();wait(21);} };
    auto active=[&]{return get("projectCardTransition");};
    QTest::mouseMove(w,{75,68});wait(220);
    frames(9);
    auto verifyFlight=[&](const char *entryPoint, const char *before, const char *after, bool back) {
        click(entryPoint);
        auto *transition=active();
        expect(transition && get(before) && !get(after),"old screen remains while the flight starts");
        bool movementBefore=false, movementAfter=false, reachedPortal=false;
        QList<qreal> doorPhases;
        int parkedOpen=0;
        bool hingeMovesAtRest=false, bounded=true, impulse=false, overshoots=false;
        int stillOnEntry=0;
        qreal lastDepth=0;
        bool movedOnEntry=false;
        for(int n=0;active() && n<140;++n) {
            const auto depth=transition->property("depth").toDouble();
            const auto zoom=transition->property("cameraZoom").toDouble();
            const auto gate=transition->property("visibilityGate").toDouble();
            if (auto *door=get("projectPortalDoor")) {
                const auto hinge=door->property("open").toDouble();
                doorPhases << hinge;
                if (depth==0 && hinge>.99) ++parkedOpen;
                if (depth==0 && hinge>.1 && hinge<.85) hingeMovesAtRest=true;
                if (!back) {
                    if (depth==0 && door->property("presence").toDouble()>.97) ++stillOnEntry;
                    if (hinge>1.025) overshoots=true;
                    if (depth>.005) {
                        if (hinge<.985 || (movedOnEntry && depth<.97 && depth<lastDepth))
                            expect(false,"camera waits while the door opens, then accelerates in one direction");
                        movedOnEntry=true;
                        lastDepth=depth;
                    }
                }
                if (transition->property("shock").toDouble()>.18) impulse=true;
                const auto card=door->property("bounds").toRectF();
                bounded &= door->property("portalWidth").toDouble()<card.width()*.50
                        && door->property("portalHeight").toDouble()<card.height()*.65;
                if (depth>.32 && hinge<.985) expect(false,"door is fully open during the fast flight");
                const auto center=door->property("center").toPointF();
                const auto x=transition->property("cameraX").toDouble() +
                             transition->property("centerX").toDouble()*zoom;
                const auto y=transition->property("cameraY").toDouble() +
                             transition->property("centerY").toDouble()*zoom;
                expect(qAbs(center.x()-x)<1 && qAbs(center.y()-y)<1,
                       "door is centered in the complete project card");
            }
            if (get(before) && qAbs(zoom-1)>.021 && gate<.95) movementBefore=true;
            if (get(after) && qAbs(zoom-1)>.021 && gate<.95) movementAfter=true;
            if (gate>.99 && depth>.99) {
                reachedPortal=true;
                if (transition->property("libraryVisible").toBool()) {
                    const auto x=transition->property("cameraX").toDouble() +
                                 transition->property("centerX").toDouble()*zoom;
                    const auto y=transition->property("cameraY").toDouble() +
                                 transition->property("centerY").toDouble()*zoom;
                    expect(qAbs(x-w->width()/2.)<1 && qAbs(y-w->height()/2.)<1,
                           "camera centers exactly on the selected project card");
                }
            }
            if (get(after) && !reachedPortal) expect(false,"page swap must be hidden at the deepest point");
            render();wait(15);
        }
        expect(movementBefore && movementAfter && reachedPortal && get(after) && !active(),
               back ? "camera pulls back from the project into the library"
                    : "camera flies through the project card into the editor");
        expect(!doorPhases.isEmpty() &&
               (back ? doorPhases.first()>.9 && doorPhases.last()<.1 : doorPhases.first()<.1 && doorPhases.last()>.9)
               && !get("projectPortalDoor"), "door opens or closes in the correct direction and disappears");
        expect(bounded && impulse && (back ? parkedOpen>=3 && hingeMovesAtRest
                                          : stillOnEntry>=3 && parkedOpen>=3 && movedOnEntry && overshoots),
               "compact door has impact and camera stays still before the flight");
        expect(qAbs(transition->property("cameraZoom").toDouble()-1)<.001,
               "scene is reset to normal viewing size");
    };
    verifyFlight("project0","catalogHome","workspace",false);
    expect(w->activeFocusItem() && w->activeFocusItem()->objectName()=="page","canvas regains keyboard focus");
    frames(12);
    verifyFlight("home","workspace","catalogHome",true);
    expect(get("project0"),"project is back in its library slot");
    frames(8);
    auto *prefs=w->findChild<QObject*>("teapotMenuPreferences");
    expect(prefs && prefs->setProperty("motion",false),"animations can be disabled");
    click("project0");wait();
    expect(get("workspace") && !active(),"open is immediate with animations disabled");
    click("home");wait();
    expect(get("catalogHome") && !active(),"return is immediate with animations disabled");
    prefs->setProperty("motion",true);
    QMetaObject::invokeMethod(w,"beginImport");wait(250);
    expect(get("importDialog") || w->findChild<QObject*>("importDialog"),"new project dialog opens");
    auto *title=get("titleInput");
    expect(title,"title input");
    title->setProperty("text",QString("Новая карусель"));
    if(auto *ocr=get("ocr")) ocr->setProperty("checked",false);
    db.files({QUrl::fromLocalFile(QDir::current().absoluteFilePath("carte.png"))});wait(400);
    click("commit");
    expect(until([&]{return active();}),"newly created project uses the transition too");
    expect(until([&]{return !active() && get("workspace");}),"new project reaches the editor");
    return 0;
}

#pragma once
#include <QQmlProperty>
#include <QTest>
inline int themesLocalesCheck(QQuickWindow *w, Studio &db) {
    auto wait=[](int ms=230){ QTest::qWait(ms); };
    auto item=[&](const char *name){return lookup(w->contentItem(),QString::fromLatin1(name));};
    auto require=[&](bool ok,const char *label) {
        if (!ok) { qCritical().noquote()<<"FAIL"<<label<<db.notice; w->grabWindow().save("integration-failed.png"); exit(1); }
        qInfo().noquote()<<"PASS"<<label;
    };
    auto click=[&](const char *name) {
        auto *o=item(name); require(o && o->isEnabled(), name);
        const auto center=o->mapToScene(o->boundingRect().center()).toPoint();
        require(QRect(QPoint(0,0),w->size()).contains(center),"control inside window");
        QTest::mouseClick(w,Qt::LeftButton,{},center); wait(460);
    };
    auto checkBound=[&](const char *name) {
        auto *o=item(name); require(o && o->width()>8 && o->height()>8,name);
        require(QRectF(QPointF(0,0),QSizeF(w->size())).contains(o->mapRectToScene(o->boundingRect()).center()),"control stays in window");
    };
    auto save=[&](QString tag){require(w->grabWindow().save(tag+".png"),"capture");};
    auto chooseLanguage=[&](const QString &code, bool keyboard=false) {
        auto *picker=item("languagePicker");
        require(picker && picker->property("count").toInt() >= 2, "one picker lists both locales");
        click("languagePicker");
        require(item("languageOption-ru") && item("languageOption-en"), "language menu displays both options");
        if (keyboard) {
            QTest::keyClick(w, code=="en" ? Qt::Key_Down : Qt::Key_Up);
            QTest::keyClick(w, Qt::Key_Return);
            wait(460);
        } else {
            click(code == "en" ? "languageOption-en" : "languageOption-ru");
        }
        require(w->property("uiLanguage").toString() == code, "selection changes the application language");
        require(picker->property("currentValue").toString() == code, "selected language is also shown in the closed picker");
        require(!item("languageOption-ru"), "language menu closes after selection");
    };
    auto chooseTheme=[&](bool night) {
        auto *o=item("nightThemeSetting");
        auto *wave=w->findChild<QObject*>("themeTransition");
        const auto center=o->mapToScene(o->boundingRect().center()).toPoint();
        QTest::mouseClick(w,Qt::LeftButton,{},center);
        require(wave->property("held").toBool(),"wave starts on theme click");
        require(w->property("night").toBool()!=night && o->property("checked").toBool()!=night,
                "palette and switch wait until covered");
        for (int i=0; i<70 && !wave->property("revealing").toBool(); ++i) wait(18);
        require(w->property("night").toBool()==night && o->property("checked").toBool()==night,
                "palette and switch commit before reveal");
        for (int i=0; i<70 && wave->property("held").toBool(); ++i) wait(18);
        require(!wave->property("held").toBool(),"wave finishes normally");
        wait();
    };
    auto showModeList=[&](QString tag) {
        click("rewriteMode");
        auto *option=item("rewriteModeOption-1");
        require(option,"themed provider dropdown shows options");
        const auto center=option->mapToScene(option->boundingRect().center()).toPoint();
        QTest::mouseMove(w,center); wait(200);
        auto *ink=option->property("contentItem").value<QObject*>();
        require(ink && ink->property("visible").toBool() &&
                !ink->property("text").toString().isEmpty() && ink->property("color").value<QColor>().alpha()>0,
                "the hovered provider row retains its label");
        save(tag);
        QTest::keyClick(w,Qt::Key_Escape);
        wait();
    };
    QTest::qWait(400);
    if(qEnvironmentVariableIsSet("TG_VERIFY_SAVED")) {
        require(w->property("uiLanguage").toString()=="en" && w->property("night").toBool(),"English and night preferences survive restart");
        return 0;
    }
    w->resize(1366,768); w->requestActivate(); wait();
    QTest::keyClick(w,Qt::Key_Down); wait(520);
    require(item("settingsShelf"),"settings reached from library");
    auto fullscreen=[&](QWindow::Visibility before) {
        require(w->visibility()==before,"window starts at expected visibility");
        QTest::keyClick(w,Qt::Key_F11); wait(250);
        require(w->visibility()==QWindow::FullScreen,"F11 enters fullscreen");
        QTest::keyClick(w,Qt::Key_F11); wait(250);
        require(w->visibility()==before,"F11 restores the prior window mode");
    };
    fullscreen(QWindow::Windowed);
    w->showMaximized(); wait(250);
    fullscreen(QWindow::Maximized);
    w->showNormal(); w->resize(1366,768); wait();
    if(w->property("night").toBool()) click("nightThemeSetting");
    if(w->property("uiLanguage").toString()!="ru") chooseLanguage("ru");
    save("Settings-RU-Day");
    showModeList("Rewrite-Modes-Day");
    click("languagePicker");
    require(item("languageOption-ru") && item("languageOption-en"),"day language menu is visible");
    save("Language-RU-Day");
    QTest::keyClick(w,Qt::Key_Escape); wait();
    chooseLanguage("en");
    require(w->property("uiLanguage").toString()=="en","English chosen in settings");
    require(item("nightThemeSetting")->property("text").toString().contains("Night",Qt::CaseInsensitive),"displayed toggle translated");
    click("motionSetting");
    chooseTheme(true);
    chooseTheme(false);
    chooseTheme(true);
    click("motionSetting");
    save("Settings-EN-Night");
    showModeList("Rewrite-Modes-Night");
    click("languagePicker");
    require(item("languageOption-ru") && item("languageOption-en"),"night language menu is visible");
    save("Language-EN-Night");
    QTest::keyClick(w,Qt::Key_Escape); wait();
    chooseLanguage("ru",true);
    chooseLanguage("en");
    for(auto s:{QSize(1000,660),QSize(1280,720),QSize(1366,768),QSize(1920,1080)}) {
        w->resize(s);wait(280);
        for(auto id:{"languagePicker","nightThemeSetting","skipStartupSetting"}) checkBound(id);
    }
    w->resize(1000,660); wait();
    auto *picker = item("languagePicker");
    const auto compact = picker->mapRectToScene(picker->boundingRect());
    const auto realLanguages = LocaleUi::languages();
    QVariantList expanded = realLanguages;
    for (int i=0; i<10; ++i)
        expanded.append(QVariantMap{{"code",QString("test-%1").arg(i)},
                                    {"name", QString("Long additional language name %1").arg(i)}});
    require(picker->setProperty("model",expanded), "inject test list without adding fake locales to the application");
    wait();
    require(picker->property("currentValue").toString()=="en","changing the list keeps the selected language");
    click("languagePicker");
    auto *popup = picker->property("popup").value<QObject*>();
    require(popup && popup->property("height").toReal()<=192,"twelve choices leave at most five visible rows");
    require(picker->mapRectToScene(picker->boundingRect())==compact,"a long list does not change settings layout");
    for (int i=0; i<expanded.size(); ++i) QTest::keyClick(w,Qt::Key_Down);
    wait();
    require(picker->property("highlightedIndex").toInt() == 11,"the long language menu scrolls all the way to its last option");
    checkBound("languageOption-test-9");
    QTest::keyClick(w,Qt::Key_Escape); wait();
    require(w->property("uiLanguage").toString()=="en","closing the long list without selection preserves language");
    picker->setProperty("model",realLanguages);
    w->resize(1240,780);wait();
    auto sample=QDir::currentPath()+"/theme-fixtures";
    samples(sample);
    const auto files=QDir(sample).entryList({"*.png"},QDir::Files);
    require(!files.isEmpty(),"editor source image exists");
    db.files({QUrl::fromLocalFile(sample+"/"+files.first())});
    db.commit("Tea room · example", false, false);
    QElapsedTimer job;job.start();
    while(!db.busy.isEmpty()&&job.elapsed()<10000)wait(25);
    wait(340);
    require(item("page") && db.busy.isEmpty(),"editor opened");
    auto *workspace=item("workspace");
    require(workspace,"editor workspace");
    const auto focused=workspace->property("stealth");
    fullscreen(QWindow::Windowed);
    require(workspace->property("stealth")==focused,"fullscreen does not change F9 focus mode");
    db.action("add");
    db.apply({{"text","Original example for the tea room."}});
    wait();
    save("Editor-EN-Night");
    auto *rewrite=item("rewriteText");
    if (!rewrite) rewrite=item("compactRewrite");
    if(!rewrite) {
        auto *ins=item("textInspector");
        require(ins,"text inspector");
        for (auto *o:ins->findChildren<QQuickItem *>()) {
            if (o->property("text").toString().contains("Rewrite",Qt::CaseInsensitive)
                && o->metaObject()->indexOfSignal("clicked()")>=0) {rewrite=o;break;}
        }
    }
    require(rewrite&&rewrite->isEnabled(),"rewrite action available");
    QMetaObject::invokeMethod(rewrite,"clicked"); wait(300);
    require(item("rewriteSetupCloud") && item("rewriteSetupLocal") && !item("rewriteInstruction"),
            "first use opens provider choice over editor");
    fullscreen(QWindow::Windowed);
    require(item("rewriteSetupCloud") && item("rewriteSetupLocal"),"F11 preserves the open in-app modal");
    save("AI-Setup-Choice");
    click("rewriteSetupCloud");
    click("geminiHelpButton");
    save("AI-Gemini-Guide");
    QTest::keyClick(w,Qt::Key_Escape); wait();
    QTest::keyClick(w,Qt::Key_Escape); wait();
    require(!item("rewriteInstruction"),"closing the unconfigured setup does not admit the AI editor");
    auto mastGeometry=[&]() {
        QList<QRectF> geometry;
        for (auto *name : {"home","editorProjectTitle","editorProjectStatus","editorUndo","editorRedo","editorHeaderFlourish"}) {
            auto *target = item(name);
            geometry.append(target ? target->mapRectToScene(target->boundingRect()) : QRectF());
        }
        return geometry;
    };
    QMap<int,QList<QRectF>> beforeProgress;
    if (qEnvironmentVariableIsSet("TG_INSTALL_TRACKER_UI")) {
        for (int width : {1920,1240,1000}) {
            w->resize(width,780); wait(125);
            beforeProgress.insert(width,mastGeometry());
        }
        w->resize(1240,780); wait(150);
    }
    QMetaObject::invokeMethod(rewrite,"clicked"); wait(300);
    require(item("rewriteSetupCloud") && !item("rewriteInstruction"),"unconfigured AI always opens setup again");
    if (qEnvironmentVariableIsSet("TG_OLLAMA_UI")) {
        click("rewriteSetupLocal");
        require(item("localModelInstall"),"when runtime is present the model can be installed from the dialog");
        click("localModelInstall");
        require(item("localModelProgress"),"download progress is visible");
        const auto p=item("localModelProgress")->property("progress").toDouble();
        require(p>.01 && p<.99,"progress reflects bytes reported by Ollama");
        save("AI-Model-Progress");
        if (qEnvironmentVariableIsSet("TG_INSTALL_TRACKER_UI")) {
            QTest::keyClick(w,Qt::Key_Escape); wait();
            auto *headerProgress=item("editorModelTracker");
            require(headerProgress && headerProgress->property("phase").toString()=="downloading" &&
                    headerProgress->property("progress").toDouble()>.01, "dismissed setup keeps editor progress visible");
            auto verifyHeader=[&](int width) {
                w->resize(width,780); wait(130);
                require(w->width()==width, "requested header test width");
                require(mastGeometry()==beforeProgress.value(width),
                        "task does not change project, labels, ornament or Undo/Redo geometry");
                auto *flourish=item("editorHeaderFlourish");
                auto *undo=item("editorUndo");
                require(flourish && undo,"flourish stays visible with active tasks");
                const auto track=headerProgress->mapRectToScene(headerProgress->boundingRect());
                const auto art=flourish->mapRectToScene(flourish->boundingRect());
                const auto button=undo->mapRectToScene(undo->boundingRect());
                const auto title=item("editorProjectTitle");
                require(headerProgress->isVisible() && track.left() > title->mapRectToScene(title->boundingRect()).right()
                        && track.right() < art.left() && art.right() < button.left(),"tracker takes only free space");
                require(!title->property("truncated").toBool(),"project title is not truncated");
                return track.width();
            };
            const auto wide=verifyHeader(1920);
            save("AI-Editor-Tracker-Wide");
            verifyHeader(1240);
            const auto narrow=verifyHeader(1000);
            save("AI-Editor-Tracker-Narrow");
            require(wide==198 && narrow<wide,"the tracker alone shrinks on a narrower window");
            auto *workspace=item("workspace");
            const auto oldTitle=workspace->property("projectName");
            bool iconMode=false;
            for (int n=1;n<52 && !iconMode;++n) {
                workspace->setProperty("projectName",QString("Long project · ") + QString(n,'W'));
                wait(18);
                iconMode=headerProgress->isVisible() && headerProgress->property("iconOnly").toBool();
            }
            require(iconMode,"tracker switches to an icon when the gap is small");
            save("AI-Editor-Tracker-Tiny");
            click("editorModelTracker");
            require(item("editorModelTrackerCancel"),"compact icon still opens full details");
            QTest::keyClick(w,Qt::Key_Escape); wait();
            workspace->setProperty("projectName",oldTitle);
            w->resize(1240,780); wait(180);
            require(headerProgress->setProperty("fontDownloading",true),"simulate independent font download");
            click("editorModelTracker");
            require(item("editorModelTrackerFont") && headerProgress->property("runningCount").toInt() == 2,
                    "header details list both background jobs");
            save("AI-Editor-Multiple-Tasks");
            headerProgress->setProperty("fontDownloading",false);
            require(item("editorModelTrackerCancel"),"editor details offer a cancel action");
            save("AI-Editor-Tracker-Details");
            QTest::keyClick(w,Qt::Key_Escape); wait();
            click("home");
            if (!item("settingsShelf")) {
                QTest::keyClick(w,Qt::Key_Down); wait(550);
            }
            auto *shelfContent = item("settingsContent");
            auto *jump = item("localProgressToStorage");
            require(shelfContent && jump, "AI settings link to the storage download tracker");
            const auto travel = jump->mapToScene(jump->boundingRect().center()).y() - (w->height() - 115);
            shelfContent->setProperty("contentY", qMax(0., travel));
            wait(110);
            click("localProgressToStorage");
            auto *settingsProgress=item("settingsModelTracker");
            auto *memory = item("memoryCard");
            require(memory && settingsProgress &&
                    memory->mapRectToScene(memory->boundingRect()).contains(
                        settingsProgress->mapRectToScene(settingsProgress->boundingRect())),
                    "storage owns the settings download tracker");
            require(settingsProgress->mapToScene(settingsProgress->boundingRect().center()).y() < w->height(),
                    "storage download tracker is in view");
            require(settingsProgress && settingsProgress->property("phase").toString()=="downloading" &&
                    settingsProgress->property("progress").toDouble()>.01, "settings show the same background download");
            save("AI-Settings-Tracker");
            for (int i=0; i<270 && settingsProgress->property("phase").toString()!="ready"; ++i) wait(30);
            require(settingsProgress->property("phase").toString()=="ready", "settings keep completion visible until dismissed");
            click("settingsModelTracker");
            click("settingsModelTrackerDismiss");
            require(!item("settingsModelTracker"), "dismissing the notification hides it without uninstalling the model");
            return 0;
        }
        for (int i=0; i<100 && !item("rewriteSetupContinue")->isEnabled(); ++i) wait(38);
        require(item("rewriteSetupContinue")->isEnabled(),"installed model enables Continue");
        click("rewriteSetupContinue");
    } else {
        return 0;
    }
    require(item("rewriteInstruction")&&item("rewriteSource")&&item("rewriteDraft"),"distinct instruction, source and preview");
    require(!item("rewriteGenerate")->isEnabled(),"empty instruction cannot send cloud request");
    save("Rewrite-EN-Night");
    auto *draft=item("rewriteDraft");
    draft->forceActiveFocus();
    QGuiApplication::clipboard()->setText("A shorter and warmer example.");
    QTest::keyClick(w,Qt::Key_A,Qt::ControlModifier);
    QTest::keyClick(w,Qt::Key_V,Qt::ControlModifier);
    wait();
    require(draft->property("text").toString()=="A shorter and warmer example.","manual text entered into draft");
    const auto current=[&](){return db.slide().value("layers").toList().value(db.selected).toMap().value("text").toString();};
    require(current()=="Original example for the tea room.","original not modified by editing draft");
    click("rewriteApply");
    require(current()=="A shorter and warmer example.","manual draft applied to original layer");
    return 0;
}

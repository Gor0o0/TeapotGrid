#pragma once
inline int exit35Check(QQuickWindow *w, Studio &) {
    const auto width=qEnvironmentVariableIntValue("TG_EXIT35");
    w->resize(width,width==1024?680:768);
    auto wait=[] {QTest::qWait(650);};
    auto get=[&](QString id){return lookup(w->contentItem(),id);};
    auto check=[&](bool ok,QString note){
        if(!ok){qCritical().noquote()<<"FAIL"<<note;exit(1);}
        qInfo().noquote()<<"PASS"<<note;
    };
    auto click=[&](QString id){
        auto *o=get(id);
        check(o!=nullptr,"control "+id);
        QTest::mouseClick(w,Qt::LeftButton,{},o->mapToScene(o->boundingRect().center()).toPoint());
        wait();
    };
    auto openWheel=[&]{QTest::mouseMove(w,QPoint(65,w->height()/2)); wait();};
    wait();
    openWheel();click("toAuthor");
    check(get("authorCredits") && get("authorHall"),"author backdrop available");
    click("toExit");
    QTest::mouseMove(w,QPoint(w->width()-88,65)); QTest::qWait(950);
    auto *content=get("exitPrompt");
    check(content && get("authorCredits") && get("authorHall"),"exit overlays the same screen");
    const auto c=content->mapToScene(content->boundingRect().center());
    check(qAbs(c.x()-w->width()/2.0)<2 && qAbs(c.y()-w->height()/2.0)<2,"modal centered");
    check(get("stayInApp") && get("stayInApp")->hasActiveFocus(),"safe action focused");
    auto capture=[&] {
        auto *headline=get("exitPhrase");
        const auto text=headline->property("text").toString();
        check(headline->property("contentWidth").toDouble()<=headline->width()+1,"headline fits");
        if (text.startsWith("Оставим чашки")) check(w->grabWindow().save("Cups36.png"),"capture new cups headline");
        if (text.startsWith("Заглянем")) check(w->grabWindow().save("Later36.png"),"capture new later headline");
        return text;
    };
    const auto first=capture();
    check(w->grabWindow().save("Exit35.png"),"capture modal");
    QTest::keyClick(w,Qt::Key_Escape);wait();
    check(!get("exitPrompt") && get("authorHall") && w->isVisible(),"Escape preserves the current page");
    openWheel();click("toExit");
    const auto second=capture();
    check(first != second,"two openings use different headlines");
    click("stayInApp");
    check(!get("exitPrompt") && get("authorHall"),"Stay preserves the current page");
    get("catalogHome")->forceActiveFocus();
    QTest::keyClick(w,Qt::Key_Down);wait();
    check(get("authorHall") && !get("exitPrompt"),"highlighting exit by keyboard does not change page");
    QTest::keyClick(w,Qt::Key_Return);wait();
    check(get("exitPrompt") && get("authorHall"),"keyboard activates exit without a page transition");
    QSet<QString> phrases{first,second,capture()};
    check(phrases.size()==3,"first three headlines differ");
    QString previous;
    for (int i=3;i<7;++i) {
        QTest::keyClick(w,Qt::Key_Escape);wait();
        openWheel();click("toExit");
        const auto text=capture();
        if (i<6) {
            check(!phrases.contains(text), "headlines do not repeat within the cycle");
            phrases.insert(text);
        } else
            check(previous != text && phrases.size()==6, "next cycle never starts with the last headline");
        previous=text;
    }
    check(phrases.contains("Оставим чашки на столе?") && phrases.contains("Заглянем позже?"),"both requested headlines entered the cycle");
    click("confirmPage");
    check(!w->isVisible(),"confirmed exit closes the app");
    return 0;
}

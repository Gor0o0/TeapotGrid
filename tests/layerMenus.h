#pragma once
inline int layerMenusCheck(QQuickWindow *w, Studio &db) {
    auto wait=[](int ms=230){QTest::qWait(ms);};
    auto get=[&](const char *id){return lookup(w->contentItem(),QString::fromLatin1(id));};
    auto expect=[&](bool ok,const char *label) {
        if (!ok) {
            qCritical().noquote()<<"FAIL"<<label;
            w->grabWindow().save("Layer-Menus-Failure.png");
            exit(1);
        }
        qInfo().noquote()<<"PASS"<<label;
    };
    auto click=[&](const char *id,Qt::MouseButton button=Qt::LeftButton) {
        auto *item=get(id);
        expect(item && item->isEnabled(),id);
        const auto local=QPointF(item->width()*.64,item->height()*.39);
        const auto at=item->mapToScene(local).toPoint();
        QTest::mouseMove(w,at);wait(60);
        QTest::mouseClick(w,button,{},at);wait();
        return at;
    };
    auto key=[&](Qt::Key key){QTest::keyClick(w,key);wait();};
    auto layers=[&](){return db.slide().value("layers").toList();};
    auto hidden=[&](int i){return layers().at(i).toMap().value("hidden").toBool();};
    auto checkAnchor=[&](const char *body,QPoint clickPoint) {
        const auto *panel=get(body);
        expect(panel,body);
        const QRectF box=panel->mapRectToScene(panel->boundingRect());
        const auto dx=std::min(qAbs(box.left()-clickPoint.x()),qAbs(box.right()-clickPoint.x()));
        const auto dy=std::min(qAbs(box.top()-clickPoint.y()),qAbs(box.bottom()-clickPoint.y()));
        expect(dx<22 && dy<22 && w->contentItem()->boundingRect().contains(box),"popup opens adjacent to actual mouse position");
    };
    w->resize(1240,780);w->requestActivate();wait();
    QImage background(500,500,QImage::Format_RGB32);background.fill(QColor("#996b88"));background.save("layers-art.png");
    db.files({QUrl::fromLocalFile(QDir::current().absoluteFilePath("layers-art.png"))});
    db.commit("Чайный каталог",false);wait(450);
    db.apply({{"text","Чёрный чай"},{"y",.22}});
    db.action("add");db.apply({{"text","Розы на столе"},{"y",.58}});
    db.action("add");db.apply({{"text","Фарфоровая чашка"},{"y",.80}});wait();
    expect(layers().size()==3 && !get("editLayer"),"three layers and no old Edit button");
    checkAnchor("bulkLayerCommands",click("layerMenuKey"));
    expect(!get("layerDuplicate") && get("hideAllLayers") && get("selectAllLayers"),"top menu offers batch-only actions");
    w->grabWindow().save("Layer-Menus-Bulk.png");
    click("hideAllLayers");
    expect(hidden(0)&&hidden(1)&&hidden(2),"hide all updates every layer together");
    db.action("undo");wait();
    expect(!hidden(0)&&!hidden(1)&&!hidden(2),"one undo restores all previous visibility");
    db.action("redo");wait();
    click("layerMenuKey");click("showAllLayers");
    expect(!hidden(0)&&!hidden(1)&&!hidden(2),"show all restores every layer");
    click("layerMenuKey");click("selectAllLayers");
    expect(db.selection().size()==3,"select visible layers builds a group");
    checkAnchor("compactLayerCommands",click("layerMenu1"));
    expect(!get("hideAllLayers") && get("layerDuplicate") && db.selected==1 && db.selection().size()==1,
           "per-layer menu switches to exactly the selected row");
    w->grabWindow().save("Layer-Menus-Row.png");
    click("layerHide");
    expect(!hidden(0)&&hidden(1)&&!hidden(2),"layer menu never changes neighboring layers");
    click("expandLayers");
    checkAnchor("compactLayerCommands",click("expanded-layerMenu2"));
    expect(db.selected==2,"expanded list menu addresses the correct row");
    key(Qt::Key_Escape);
    expect(!get("compactLayerCommands") && get("expandedLayerBrowser"),"Escape closes only the submenu");
    key(Qt::Key_Escape);
    w->resize(1000,660);wait();
    QTest::keyClick(w,Qt::Key_2,Qt::ControlModifier);wait();
    expect(get("layerMenu2") && get("layerEye2"),"compact inspector keeps per-layer menu and eye");
    checkAnchor("compactLayerCommands",click("layerMenu2"));
    return 0;
}

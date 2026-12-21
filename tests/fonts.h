#pragma once
#include <QSaveFile>

inline int fontsCheck(QQuickWindow *window, Studio &db, StudioFonts &fonts, bool again) {
    auto waitFor = [](auto condition, int ms = 5000) {
        QElapsedTimer time;
        time.start();
        while (!condition() && time.elapsed() < ms) QTest::qWait(35);
        return condition();
    };
    bool ok = true;
    auto expect = [&](bool found, const char *description) {
        if (found) qInfo().noquote() << "PASS" << description;
        else { qCritical().noquote() << "FAIL" << description; ok = false; }
    };
    auto click = [&](const char *name) {
        auto item = lookup(window->contentItem(), name);
        if (!item) { qCritical() << "Missing" << name; return false; }
        QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier,
                          item->mapToScene(item->boundingRect().center()).toPoint());
        QTest::qWait(90);
        return true;
    };
    auto layer = [&] { return db.slide().value("layers").toList().value(0).toMap(); };
    auto ink = [](Map style) {
        QImage canvas(1000, 1000, QImage::Format_RGB32);
        canvas.fill(Qt::white);
        QPainter paint(&canvas);
        Project::draw(paint, style, 1.);
        paint.end();
        return canvas;
    };
    if (again) {
        expect(db.catalog.size() == 1, "project in library on restart");
        if (db.catalog.isEmpty()) return 1;
        db.open(db.catalog.first().toMap().value("id").toString());
        expect(layer().value("fontId") == "caveat", "font id persisted");
        expect(StudioFonts::family("caveat") == "Caveat", "project font registered without cache");
        expect(ink(layer()) == QImage("font-proof.png").convertToFormat(QImage::Format_RGB32),
               "same rendered composition after restart");
        return ok ? 0 : 1;
    }
    QImage background(500, 500, QImage::Format_RGB32);
    background.fill(Qt::white);
    background.save("font-background.png");
    db.files({QUrl::fromLocalFile(QDir::current().absoluteFilePath("font-background.png"))});
    db.commit("Проверка шрифтов", false);
    expect(waitFor([&] { return !db.path.isEmpty() && db.busy.isEmpty(); }), "created draft");
    if (db.path.isEmpty()) return 1;
    db.apply({{"text", "Tea garden — Чайная"}});

    auto byId = [&](const char *id){ return lookup(window->contentItem(),QString::fromLatin1(id)); };
    int ruFonts=0;
    for (const auto &font : fonts.catalog()) ruFonts += font.toMap()["cyrillic"].toBool();
    expect(fonts.catalog().size() == 35 && ruFonts == 32, "verified catalog has 35 online families, 32 with Cyrillic");
    expect(click("fontPickerButton"), "font picker button");
    auto *search=byId("fontSearch");
    auto *scroll=byId("fontCatalogList");
    if (!search || !scroll) return 1;
    window->grabWindow().save("fonts-picker.png");
    expect(scroll->property("contentHeight").toReal() > scroll->height()*3, "font list stays compact and scrollable");
    search->setProperty("text","Bebas"); QTest::qWait(150);
    expect(byId("chooseFont-bebasneue") && !byId("chooseFont-caveat"), "find family by name");
    expect(click("fontFilterButton"), "separate font filter opens");
    expect(click("fontCyrillicFilter"), "apply Cyrillic requirement");
    expect(!byId("chooseFont-bebasneue"), "Latin-only family excluded by Cyrillic filter");
    search->setProperty("text",""); QTest::qWait(120);
    auto *styleTrigger = byId("fontStylesTrigger");
    if (!styleTrigger) return 1;
    auto move = [&](QQuickItem *item) {
        QTest::mouseMove(window, item->mapToScene(item->boundingRect().center()).toPoint());
        QTest::qWait(270);
    };
    expect(!byId("fontStyle-serif"), "styles start collapsed");
    window->grabWindow().save("fonts-filter-compact.png");
    move(styleTrigger);
    auto *styleOption = byId("fontStyle-serif");
    expect(styleOption, "hover opens styles");
    if (!styleOption) return 1;
    move(styleOption);
    expect(styleOption->isVisible(), "styles remain available while hovering over options");
    window->grabWindow().save("fonts-filter-hover.png");
    expect(click("fontStyle-serif"), "choose Serif category");
    move(byId("fontCyrillicFilter"));
    expect(!byId("fontStyle-serif"), "styles collapse after leaving");
    expect(byId("chooseFont-alice") && !byId("chooseFont-roboto"), "Cyrillic and Serif filters combine");
    window->grabWindow().save("fonts-filter.png");
    QTest::keyClick(window, Qt::Key_Escape); QTest::qWait(180);
    expect(byId("fontSearch") && !byId("fontCyrillicFilter"), "Escape closes only the separate filter panel");
    search->setProperty("text","Alice"); QTest::qWait(120);
    expect(click("chooseFont-alice"), "new Google Font selected via the filtered list");
    expect(waitFor([&] { return fonts.pending().isEmpty(); }, 23000), "new font download resolved");
    expect(StudioFonts::family("alice") == "Alice" && layer().value("fontId") == "alice",
           "new font registered and used by Qt in the layer");
    expect(click("fontPickerButton"), "reopen picker");
    expect(click("fontFilterButton"), "reopen filters");
    expect(click("fontOfflineFilter"), "filter offline fonts");
    expect(byId("chooseFont-alice") && !byId("chooseFont-literata"),
           "offline filter keeps downloaded font and hides uninstalled one");
    expect(click("resetFontFilters"), "reset font filters");
    QTest::keyClick(window, Qt::Key_Escape); QTest::qWait(150);
    search = byId("fontSearch");
    if (!search) return 1;
    search->setProperty("text","Caveat"); QTest::qWait(120);
    expect(click("chooseFont-caveat"), "select font from catalog");
    expect(waitFor([&] { return fonts.pending().isEmpty(); }, 23000), "font download resolved");
    expect(layer().value("fontId") == "caveat", "selected font applied to text layer");
    if (layer().value("fontId") != "caveat") {
        qCritical() << fonts.status() << db.notice;
        return 1;
    }
    expect(StudioFonts::family("caveat") == "Caveat", "register fixed verified font");
    auto fallback = layer();
    fallback["fontId"] = "";
    expect(ink(layer()) != ink(fallback), "native preview and export painter use custom font");
    expect(ink(layer()).save("font-proof.png"), "saved rendering proof");
    db.saveSlide(true);
    expect(db.flush(), "saved project with font");
    QTest::qWait(200);
    window->grabWindow().save("fonts-editor.png");
    db.home();
    QTest::qWait(450);
    QTest::mouseMove(window, QPoint(65,365));
    QTest::qWait(550);
    expect(click("toSettings"), "settings navigation");
    QTest::qWait(450);
    expect(lookup(window->contentItem(), "motionSetting") != nullptr
           && lookup(window->contentItem(), "denseSetting") != nullptr, "appearance and library settings");
    expect(waitFor([&] { return !fonts.measuring() && fonts.sizes().value("cache").toLongLong() > 0; }),
           "measured cache on settings open");
    window->grabWindow().save("fonts-storage.png");
    if (auto *content=byId("settingsContent")) {
        content->setProperty("contentY",qMax(0.,content->property("contentHeight").toReal()-content->height()));
        QTest::qWait(200);
    }
    expect(click("clearFontCache"), "clear cache via user interface");
    expect(waitFor([&] { return !fonts.measuring() && fonts.sizes().value("cache").toLongLong() == 0; }),
           "clear actual disposable cache");
    expect(fonts.sizes().value("projects").toLongLong() > 400000, "project and pinned face remain");
    return ok ? 0 : 1;
}

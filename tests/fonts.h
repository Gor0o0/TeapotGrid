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

    expect(click("fontPickerButton"), "font picker button");
    window->grabWindow().save("fonts-picker.png");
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
    expect(click("clearFontCache"), "clear cache via user interface");
    expect(waitFor([&] { return !fonts.measuring() && fonts.sizes().value("cache").toLongLong() == 0; }),
           "clear actual disposable cache");
    expect(fonts.sizes().value("projects").toLongLong() > 400000, "project and pinned face remain");
    return ok ? 0 : 1;
}

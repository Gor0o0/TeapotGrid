#include "LocaleUi.h"
#include "Studio.h"
#include "StudioFonts.h"
#include "TypePreview.h"
#include "ImportUi.h"
#include "RewriteService.h"
#include <QDir>
#include <QGuiApplication>
#include <QIcon>
#include <QImageReader>
#include <QLockFile>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QStandardPaths>
#include <QThreadPool>
#ifdef TG_TEST
#include "../tests/checks.h"
#include "../tests/fonts.h"
#include "../tests/publicPostCheck.h"
#endif
int main(int argc, char **argv) {
#ifdef Q_OS_WIN
    if (qEnvironmentVariableIsEmpty("QT_QUICK_BACKEND"))
        qputenv("QT_QUICK_BACKEND", "software");
#endif
    QGuiApplication app(argc, argv);
    app.setApplicationName("TeapotGrid");
    QGuiApplication::setWindowIcon(QIcon(QStringLiteral(":/qml/AppIcon.png")));
    QQuickStyle::setStyle("Basic");
    QImageReader::setAllocationLimit(192);
    QThreadPool::globalInstance()->setMaxThreadCount(1);
    QString dir =
        QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation) + "/projects/";
#ifdef TG_TEST
    if (app.arguments().contains("--remote")) {
        for (auto s : {"https://t.me/durov/438", "https://t.me/telegram/400"}) {
            QTemporaryDir tmp;
            auto r = Media::fetch(s, tmp.path());
            qInfo() << s << r["error"] << r["paths"].toStringList().size()
                    << r["post"].toString().size();
        }
        return 0;
    }
    if (app.arguments().contains("--check") || app.arguments().contains("--again"))
        dir = QDir::currentPath() + "/check/projects/";
#endif
    QDir().mkpath(dir);
    QLockFile lock(dir + ".lock");
    if (!lock.tryLock(100))
        return 3;
    Studio studio(dir);
    StudioFonts studioFonts(studio);
    qmlRegisterType<TypePreview>("Teapot", 1, 0, "TypePreview");
    ImportUi ui;
    RewriteService rewriter;
    QQmlApplicationEngine engine;
    LocaleUi localeUi(engine);
    engine.rootContext()->setContextProperty("localeUi", &localeUi);
    QObject::connect(&localeUi, &LocaleUi::languageChanged, &studioFonts, &StudioFonts::availabilityChanged);
    engine.addImageProvider("queue",ui.photos);
    engine.rootContext()->setContextProperty("importUi",&ui);
    QObject::connect(&studio,&Studio::staged,&engine,[&]{ui.sync(studio.pending);});
    engine.rootContext()->setContextProperty("studio", &studio);
    engine.rootContext()->setContextProperty("studioFonts", &studioFonts);
    engine.rootContext()->setContextProperty("rewriteService", &rewriter);
#ifdef TG_TEST
    engine.rootContext()->setContextProperty("teapotTestLaunch",
        app.arguments().contains("--check") || app.arguments().contains("--again"));
#endif
    engine.load(QUrl("qrc:/qml/Main.qml"));
    if (engine.rootObjects().isEmpty())
        return 2;
#ifdef TG_TEST
    if (app.arguments().contains("--check-app-icon")) {
        const auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
        if (!window || window->icon().isNull()) return 4;
        for (int size : {16, 32, 256}) {
            const auto bitmap = window->icon().pixmap(size, size).toImage();
            if (bitmap.size() != QSize(size, size) || !bitmap.hasAlphaChannel() ||
                qAlpha(bitmap.pixel(0, 0)) != 0 || qAlpha(bitmap.pixel(size / 2, size / 2)) != 255)
                return 5;
        }
        qInfo("PASS application window icon with transparent corners at 16, 32 and 256 px");
        return 0;
    }
    if (qEnvironmentVariableIsSet("TG_PUBLIC_POST") && app.arguments().contains("--check"))
        return publicPostCheck(qobject_cast<QQuickWindow *>(engine.rootObjects().first()),studio);
    if (app.arguments().contains("--public-live")) {
        QTemporaryDir dir;
        bool passed=true;
        for(const auto &link:app.arguments().mid(2)) {
            const auto m=ImportLink::post(link,dir.path());
            qInfo().noquote() << ImportLink::source(link) << m.value("paths").toStringList().size()
                << "caption length:" << m.value("post").toString().size() << m.value("error").toString();
            passed &= !m.contains("error");
        }
        return passed ? 0 : 1;
    }
    if (qEnvironmentVariableIsSet("TG_FONTS") && (app.arguments().contains("--check") || app.arguments().contains("--again")))
        return fontsCheck(qobject_cast<QQuickWindow *>(engine.rootObjects().first()), studio,
                          studioFonts, app.arguments().contains("--again"));
    if (app.arguments().contains("--check") || app.arguments().contains("--again"))
        return checks(qobject_cast<QQuickWindow *>(engine.rootObjects().first()), studio,
                      app.arguments().contains("--again"));
#endif
    return app.exec();
}

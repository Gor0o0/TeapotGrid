#include "Studio.h"
#include "StudioFonts.h"
#include "TypePreview.h"
#include "ImportUi.h"
#include <QDir>
#include <QGuiApplication>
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
    QQmlApplicationEngine engine;
    engine.addImageProvider("queue",ui.photos);
    engine.rootContext()->setContextProperty("importUi",&ui);
    QObject::connect(&studio,&Studio::staged,&engine,[&]{ui.sync(studio.pending);});
    engine.rootContext()->setContextProperty("studio", &studio);
    engine.rootContext()->setContextProperty("studioFonts", &studioFonts);
    engine.load(QUrl("qrc:/qml/Main.qml"));
    if (engine.rootObjects().isEmpty())
        return 2;
#ifdef TG_TEST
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

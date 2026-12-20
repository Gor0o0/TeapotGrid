#include "StudioFonts.h"
#include "Studio.h"

#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDir>
#include <QDirIterator>
#include <QFontDatabase>
#include <QFutureWatcher>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QReadWriteLock>
#include <QSaveFile>
#include <QStandardPaths>
#include <QTimer>
#include <QtConcurrentRun>

namespace {
struct Face {
    const char *id, *name, *style, *sha256;
};
constexpr Face faces[] = {
    {"manrope", "Manrope", "Современный", "3ae11c49db0455a3cc33e37d380f20fdb8c7f8b41dc07625c177e3d87a9d6ae6"},
    {"comfortaa", "Comfortaa", "Округлый", "0fc3f45dc48b614db9c39181502544b37217ecbf8bee2fb35886992bc96c5bd3"},
    {"caveat", "Caveat", "Рукописный", "0bdb6b660482d31531b3945849fba5916b3ef8695da7024a9e6b9ee3c4157988"}
};
constexpr qint64 maxFontSize = 1024 * 1024;
QReadWriteLock registeredLock;
QHash<QString, QString> registered;

const Face *findFace(const QString &id) {
    for (const auto &face : faces)
        if (id == QLatin1String(face.id)) return &face;
    return nullptr;
}

QString fileFor(const QString &dir, const QString &id) {
    return QDir(dir).filePath(id + ".ttf");
}

bool valid(const Face &face, const QByteArray &data) {
    return data.size() >= 4096 && data.size() <= maxFontSize
        && QCryptographicHash::hash(data, QCryptographicHash::Sha256).toHex() == face.sha256;
}

QByteArray readFont(const Face &face, const QString &dir) {
    const auto path = fileFor(dir, face.id);
    QFile file(path);
    if (QFileInfo(path).isSymLink() || !file.open(QIODevice::ReadOnly)
            || file.size() < 4096 || file.size() > maxFontSize) return {};
    auto bytes = file.read(maxFontSize + 1);
    return valid(face, bytes) ? bytes : QByteArray();
}

bool saveBytes(const QString &path, const QByteArray &bytes) {
    if (QFileInfo(path).isSymLink()) return false;
    QSaveFile file(path);
    return !bytes.isEmpty() && file.open(QIODevice::WriteOnly)
        && file.write(bytes) == bytes.size() && file.commit();
}

bool registerFont(const Face &face, const QByteArray &bytes) {
    if (!valid(face, bytes)) return false;
    {
        QReadLocker lock(&registeredLock);
        if (registered.contains(face.id)) return true;
    }
    const auto handle = QFontDatabase::addApplicationFontFromData(bytes);
    const auto families = QFontDatabase::applicationFontFamilies(handle);
    if (families.isEmpty()) return false;
    QWriteLocker lock(&registeredLock);
    registered.insert(face.id, families.first());
    return true;
}

qint64 directorySize(const QString &path) {
    if (path.isEmpty() || QFileInfo(path).isSymLink()) return 0;
    QDirIterator entries(path, QDir::Files | QDir::Hidden | QDir::System | QDir::NoSymLinks,
                         QDirIterator::Subdirectories);
    qint64 bytes = 0;
    while (entries.hasNext()) {
        entries.next();
        if (entries.fileInfo().isFile()) bytes += entries.fileInfo().size();
    }
    return bytes;
}
}

StudioFonts::StudioFonts(Studio &studio)
    : m_studio(studio), m_network(new QNetworkAccessManager(this)),
      m_cache(QStandardPaths::writableLocation(QStandardPaths::CacheLocation)
              + "/font-downloads-v1") {
    connect(&studio, &Studio::changed, this, &StudioFonts::registerProject);
    registerProject();
}

QString StudioFonts::family(const QString &fontId) {
    QReadLocker lock(&registeredLock);
    return registered.value(fontId);
}

void StudioFonts::registerProject() {
    if (m_registeredProject == m_studio.path) return;
    m_registeredProject = m_studio.path;
    if (!m_registeredProject.isEmpty()) {
        const auto dir = QDir(m_registeredProject).filePath("fonts");
        if (!QFileInfo(dir).isSymLink()) {
            for (const auto &face : faces)
                registerFont(face, readFont(face, dir));
        }
    }
    emit availabilityChanged();
}

QVariantList StudioFonts::catalog() const {
    QVariantList items;
    for (const auto &face : faces) {
        const auto id = QString::fromLatin1(face.id);
        const auto inProject = !m_studio.path.isEmpty()
            && QFileInfo(fileFor(QDir(m_studio.path).filePath("fonts"), id)).isFile();
        items << QVariantMap{{"id", id}, {"name", QString::fromLatin1(face.name)},
            {"style", QString::fromUtf8(face.style)}, {"offline", inProject
               || QFileInfo(fileFor(m_cache, id)).isFile()}};
    }
    return items;
}

bool StudioFonts::applyFont(const QString &id, const QByteArray &data, const QString &project) {
    const auto face = findFace(id);
    if (!face || project.isEmpty() || project != m_studio.path || !valid(*face, data)) return false;
    const auto dir = QDir(project).filePath("fonts");
    if (QFileInfo(dir).isSymLink() || !QDir().mkpath(dir)) return false;
    const auto path = fileFor(dir, id);
    QFile license(":/qml/" + id + "-OFL.txt");
    if (!license.open(QIODevice::ReadOnly)
        || !saveBytes(QDir(dir).filePath(id + "-OFL.txt"), license.readAll())
        || (readFont(*face, dir).isEmpty() && !saveBytes(path, data))
        || !registerFont(*face, data)) return false;
    m_studio.splitHistory();
    m_studio.apply({{"fontId", id}});
    emit availabilityChanged();
    return true;
}

void StudioFonts::choose(const QString &id) {
    const auto face = findFace(id);
    const auto project = m_studio.path;
    if (!face || project.isEmpty() || !m_pending.isEmpty()) return;
    m_status.clear();
    emit progressChanged();
    auto data = readFont(*face, QDir(project).filePath("fonts"));
    if (data.isEmpty()) data = readFont(*face, m_cache);
    if (!data.isEmpty()) {
        if (applyFont(id, data, project)) emit applied();
        else {
            m_status = "Не удалось сохранить шрифт в проект. Проверьте свободное место.";
            emit progressChanged();
        }
        return;
    }
    m_detached = false;
    m_pending = id;
    m_status = "Скачиваем шрифт…";
    emit progressChanged();
    const QString origin = "https://raw.githubusercontent.com/google/fonts/"
        "ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9/ofl/";
    const QUrl url(origin + id + "/" + QString::fromLatin1(face->name) + "%5Bwght%5D.ttf");
    QNetworkRequest request(url);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
    request.setHeader(QNetworkRequest::UserAgentHeader, "TeapotGrid/0.10");
    auto *reply = m_network->get(request);
    reply->setReadBufferSize(maxFontSize + 1);
    QTimer::singleShot(20000, reply, [reply] { if (!reply->isFinished()) reply->abort(); });
    connect(reply, &QNetworkReply::readyRead, reply, [reply] {
        if (reply->bytesAvailable() > maxFontSize) reply->abort();
    });
    connect(reply, &QNetworkReply::finished, this, [this, reply, face, id, project] {
        const auto code = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const auto bytes = reply->read(maxFontSize + 1);
        m_pending.clear();
        bool success = false;
        if (reply->error() != QNetworkReply::NoError || code != 200) {
            m_status = "Не удалось скачать шрифт. Проверьте интернет или выберите шрифт с пометкой «Офлайн».";
        } else if (!valid(*face, bytes)) {
            m_status = "Скачанный файл не прошёл проверку. Шрифт не установлен.";
        } else {
            if (!QFileInfo(m_cache).isSymLink() && QDir().mkpath(m_cache))
                saveBytes(fileFor(m_cache, id), bytes);
            // A dismissed menu must never apply a late response to a different layer.
            success = !m_detached && applyFont(id, bytes, project);
            m_status = (m_detached || success) ? QString() : QStringLiteral("Не удалось сохранить шрифт в проект.");
        }
        reply->deleteLater();
        emit progressChanged();
        emit availabilityChanged();
        if (success) emit applied();
    });
}

void StudioFonts::measure() {
    if (m_measuring) { m_measureAgain = true; return; }
    m_measuring = true;
    emit sizesChanged();
    const auto executable = QCoreApplication::applicationFilePath();
    const auto projects = m_studio.root;
    const auto config = QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation);
    const auto cache = m_cache;
    auto *watcher = new QFutureWatcher<QVariantMap>(this);
    connect(watcher, &QFutureWatcher<QVariantMap>::finished, this, [this, watcher] {
        m_sizes = watcher->result();
        watcher->deleteLater();
        m_measuring = false;
        emit sizesChanged();
        if (m_measureAgain) { m_measureAgain = false; measure(); }
    });
    watcher->setFuture(QtConcurrent::run([executable, projects, config, cache] {
        const auto install = QFileInfo(executable).absoluteDir();
        const auto sizeOf = [](const QString &file) {
            const QFileInfo item(file);
            return item.isFile() && !item.isSymLink() ? item.size() : qint64(0);
        };
        auto app = sizeOf(executable);
        if (QFileInfo(install.filePath("qt.conf")).isFile()) {
            // A portable bundle can be unpacked next to unrelated work.
            // Count only folders/files belonging to our known package layout.
            for (auto relative : {"licenses", "ocr", "plugins", "qml", "Examples"})
                app += directorySize(install.filePath(relative));
            for (const auto &dll : install.entryList({"Qt6*.dll", "libgcc_s*.dll",
                      "libstdc++-6.dll", "libwinpthread-1.dll"}, QDir::Files | QDir::NoSymLinks))
                app += sizeOf(install.filePath(dll));
            app += sizeOf(install.filePath("README.txt")) + sizeOf(install.filePath("qt.conf"));
        }
        const auto proj = directorySize(projects);
        const auto cached = directorySize(cache);
        qint64 settings = 0;
        for (auto name : {"menu.ini", "private.json"})
            settings += sizeOf(QDir(config).filePath(name));
        return QVariantMap{{"app", app}, {"projects", proj}, {"cache", cached},
            {"settings", settings}, {"total", app + proj + cached + settings}};
    }));
}

void StudioFonts::clearCache() {
    if (!m_pending.isEmpty() || QFileInfo(m_cache).isSymLink()) return;
    bool ok = true;
    for (const auto &face : faces) {
        const auto path = fileFor(m_cache, face.id);
        const QFileInfo item(path);
        if ((item.exists() || item.isSymLink()) && !QFile::remove(path)) ok = false;
    }
    m_studio.say(ok ? "Кэш шрифтов очищен. Шрифты проектов сохранены."
                    : "Не удалось очистить весь кэш. Попробуйте ещё раз.");
    emit availabilityChanged();
    measure();
}

#include "LocaleText.h"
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
    const char *id, *name, *style, *category, *filename, *sha256;
    bool cyrillic;
};
// Paths and SHA-256 values refer to the same pinned upstream snapshot.
constexpr Face faces[] = {
    {"manrope", "Manrope", "Современный", "sans", "Manrope[wght].ttf", "3ae11c49db0455a3cc33e37d380f20fdb8c7f8b41dc07625c177e3d87a9d6ae6", true},
    {"comfortaa", "Comfortaa", "Округлый", "sans", "Comfortaa[wght].ttf", "0fc3f45dc48b614db9c39181502544b37217ecbf8bee2fb35886992bc96c5bd3", true},
    {"caveat", "Caveat", "Рукописный", "handwriting", "Caveat[wght].ttf", "0bdb6b660482d31531b3945849fba5916b3ef8695da7024a9e6b9ee3c4157988", true},
    {"roboto", "Roboto", "Без засечек", "sans", "Roboto[wdth,wght].ttf", "d7598e12c5dbef095ff8272cfc55da0250bd07fbdecbac8a530b9b277872a134", true},
    {"opensans", "Open Sans", "Без засечек", "sans", "OpenSans[wdth,wght].ttf", "36643644f318a812aab2d2ed3bb98f8cf0872527f835fe9398d95fe6b9adb878", true},
    {"inter", "Inter", "Без засечек", "sans", "Inter[opsz,wght].ttf", "29160a80ff49ddcab2c97711247e08b1fab27a484a329ce8b813d820dc559031", true},
    {"montserrat", "Montserrat", "Без засечек", "sans", "Montserrat[wght].ttf", "0f7b311b2f3279e4eef9b2f968bcdbab6e28f4daeb1f049f4f278a902bcd82f7", true},
    {"onest", "Onest", "Без засечек", "sans", "Onest[wght].ttf", "966c5c29b4755da84b6854d5c21dd4eaa2420225d0e9874de602de176d4a9f31", true},
    {"golostext", "Golos Text", "Без засечек", "sans", "GolosText[wght].ttf", "7beaf350d662e9304e61f0781d90ff340ed013c04b2e56607a160db444be2a4c", true},
    {"rubik", "Rubik", "Без засечек", "sans", "Rubik[wght].ttf", "1b3a7437ba2af80e465e773ed60c5036d1ba6ace492d89046dbcf18fb31e4e88", true},
    {"nunito", "Nunito", "Без засечек", "sans", "Nunito[wght].ttf", "bb55a5ca5c2042335b3991af27c4d0705d0ef41cac6164ac737fd8f2a1e85207", true},
    {"exo2", "Exo 2", "Без засечек", "sans", "Exo2[wght].ttf", "205a448676a2586f9c57c25f3d5c58ca8db7e6cf5edf7506783a010c6fe2bfb5", true},
    {"ibmplexsans", "IBM Plex Sans", "Без засечек", "sans", "IBMPlexSans[wdth,wght].ttf", "3b031aa4216174205bd8471f88a49b91f093169e9e87bd5262242bc5967fe2e3", true},
    {"arsenal", "Arsenal", "Без засечек", "sans", "Arsenal-Regular.ttf", "544784eccc5405570c8d91419739a12c2a9ee7cfc947715cee51fa060701b4c2", true},
    {"sofiasanscondensed", "Sofia Sans Condensed", "Без засечек", "sans", "SofiaSansCondensed[wght].ttf", "3282c4e1a09d14e91c5fdb10aadee93048d017fa00f857f43fdcc29c989221fd", true},
    {"playfairdisplay", "Playfair Display", "С засечками", "serif", "PlayfairDisplay[wght].ttf", "c40f2293766a503bc70cce9e512ef844a4ccb7cbcde792fe2ea31d191917d8d6", true},
    {"lora", "Lora", "С засечками", "serif", "Lora[wght].ttf", "822a6621ccbe8d97d20ac88c1c41f5615c9c2c202eaa75f272cd452aac6475a7", true},
    {"literata", "Literata", "С засечками", "serif", "Literata[opsz,wght].ttf", "b41138c9373112f32abb589cc22e8674b06ed4048b0c513be922bdd26f274440", true},
    {"vollkorn", "Vollkorn", "С засечками", "serif", "Vollkorn[wght].ttf", "4ebef434f76f80286204840354a84db79a0dc3c87deeeb791e015b70b2ade49d", true},
    {"yesevaone", "Yeseva One", "С засечками", "serif", "YesevaOne-Regular.ttf", "88362b33820f0011e163e67b1d570fecd442aa8c05eaac89d5162f9c40d9dac3", true},
    {"alice", "Alice", "С засечками", "serif", "Alice-Regular.ttf", "8212c40f10b306af9b82272ae68314de6964522b6dabf6abdaff647e74ac8b58", true},
    {"almendra", "Almendra", "С засечками", "serif", "Almendra-Regular.ttf", "b127a6121209353b53da9ce73bf9d350f74190d8384c28ede179e4fb9440f946", false},
    {"cormorant", "Cormorant", "С засечками", "serif", "Cormorant[wght].ttf", "8f12cb21f05b61649192eaff13eeeb1b5619bc524feeae672fb916974259a076", true},
    {"oswald", "Oswald", "Акцидентный", "display", "Oswald[wght].ttf", "5b38c246e255a12f5712d640d56bcced0472466fc68983d2d0410ec0457c2817", true},
    {"unbounded", "Unbounded", "Акцидентный", "display", "Unbounded[wght].ttf", "323b511be380c8d474ef030686b71aedde501f8d9cd46da558b7c40454372c3f", true},
    {"bebasneue", "Bebas Neue", "Акцидентный", "display", "BebasNeue-Regular.ttf", "08e4623805102d819f58601e46e345648846075e363b2ceb23313c2d1c83ec73", false},
    {"russoone", "Russo One", "Акцидентный", "display", "RussoOne-Regular.ttf", "bc0abcc660bd8b7ad3000ecb2898a27c58a29a50f7ec81652fa12e75148d09df", true},
    {"poiretone", "Poiret One", "Акцидентный", "display", "PoiretOne-Regular.ttf", "457f2d03263f58e5a6dbcc1b607b10dff6581e7cf9c4ebdf330ec3e6772a3558", true},
    {"marckscript", "Marck Script", "Рукописный", "handwriting", "MarckScript-Regular.ttf", "504de8cc6f919163bc9afb67b9bc208d258230c5e8d00cb82ec52474f9fafc3b", true},
    {"badscript", "Bad Script", "Рукописный", "handwriting", "BadScript-Regular.ttf", "40ec737eee65ec4efbc24ae636fa31d7d84d1ccca83ab54cd555edb72cb3eaf0", true},
    {"lobster", "Lobster", "Рукописный", "handwriting", "Lobster-Regular.ttf", "d6568e697fd50cedc0be04d8aae4127fe95add607e7bff954ca88604be80c205", true},
    {"pangolin", "Pangolin", "Рукописный", "handwriting", "Pangolin-Regular.ttf", "cf4f0a46704c7859d4943320fce6c6d06cc7dc450ef971c3676ef36f9f482299", true},
    {"dancingscript", "Dancing Script", "Рукописный", "handwriting", "DancingScript[wght].ttf", "21808625578fe8d8cd10cb684be546dca077b27cd03a53a2f1ec11dc743c924c", false},
    {"ibmplexmono", "IBM Plex Mono", "Моноширинный", "mono", "IBMPlexMono-Regular.ttf", "6a3412f058c7d8dfd9170c41e85ade48e5156ecb89356110ca57a0a27734af46", true},
    {"jetbrainsmono", "JetBrains Mono", "Моноширинный", "mono", "JetBrainsMono[wght].ttf", "48715a42ec242c21e9f02692891e147d022299a52e48d5e413e1a942193ffeda", true},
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
            {"style", QtUiText(face.style)}, {"category", QString::fromLatin1(face.category)},
            {"cyrillic", face.cyrillic}, {"offline", inProject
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
            m_status = QtUiText("Не удалось сохранить шрифт в проект. Проверьте свободное место.");
            emit progressChanged();
        }
        return;
    }
    m_detached = false;
    m_pending = id;
    m_status = QtUiText("Скачиваем шрифт…");
    emit progressChanged();
    const QString origin = "https://raw.githubusercontent.com/google/fonts/"
        "ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9/ofl/";
    const QUrl url = QUrl::fromEncoded(origin.toLatin1() + id.toLatin1() + "/"
        + QUrl::toPercentEncoding(QString::fromLatin1(face->filename)));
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
            m_status = QtUiText("Не удалось скачать шрифт. Проверьте интернет или выберите шрифт с пометкой «Офлайн».");
        } else if (!valid(*face, bytes)) {
            m_status = QtUiText("Скачанный файл не прошёл проверку. Шрифт не установлен.");
        } else {
            if (!QFileInfo(m_cache).isSymLink() && QDir().mkpath(m_cache))
                saveBytes(fileFor(m_cache, id), bytes);
            // A dismissed menu must never apply a late response to a different layer.
            success = !m_detached && applyFont(id, bytes, project);
            m_status = (m_detached || success) ? QString() : QtUiText("Не удалось сохранить шрифт в проект.");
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
    m_studio.say(ok ? QtUiText("Кэш шрифтов очищен. Шрифты проектов сохранены.")
                    : QtUiText("Не удалось очистить весь кэш. Попробуйте ещё раз."));
    emit availabilityChanged();
    measure();
}

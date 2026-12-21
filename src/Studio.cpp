#include "LocaleText.h"
#include "Studio.h"
#include "ImportLink.h"
#include "XPost.h"
#include <QDateTime>
#include <QDir>
#include <QJsonDocument>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUuid>
#include <QtConcurrent>
#include <cmath>
namespace {
Map load(QString name) {
    QFile file(name);
    if (!file.open(QIODevice::ReadOnly))
        return {};
    return QJsonDocument::fromJson(file.readAll()).toVariant().toMap();
}
bool writeMap(QString name, Map m) {
    QSaveFile f(name);
    auto bytes = QJsonDocument::fromVariant(m).toJson();
    return f.open(QIODevice::WriteOnly) && f.write(bytes) == bytes.size() && f.commit();
}
QString slideId() { return QUuid::createUuid().toString(QUuid::Id128); }
void prepareExplicitSlides(Map &project) {
    if (project.value("explicitSlides").toBool()) return;
    auto slides=project.value("slides").toList();
    if (slides.isEmpty()) return;
    auto draft=slides.at(project.value("current").toInt()).toMap();
    draft.remove("slideId");
    for (auto &v : slides) {
        auto s=v.toMap();
        s["slideId"]=slideId();
        v=s;
    }
    project["slides"]=slides;
    project["explicitSlides"]=true;
    project["draft"]=draft;
}
double lightness(QRgb px) {
    const auto alpha=qAlpha(px)/255.;
    return alpha*(0.2126*qRed(px) + 0.7152*qGreen(px) + 0.0722*qBlue(px))/255.
           + (1.-alpha)*0.90;
}
Map proposeTextPosition(const Map &s, const Map &l, const QList<QRectF> &other,
                        const QImage &sample) {
    const auto image=s["image"].toMap();
    const double r=image["h"].toDouble()/qMax(1.,image["w"].toDouble());
    const auto bounds=Project::textRect(l,r);
    const double w=bounds.width()/1000., h=bounds.height()/(1000.*r);
    const auto b=Project::background(s);
    const auto rgb=QColor(l.value("color").toString()).rgba();
    const double ink=lightness(rgb);
    const double oldX=l["x"].toDouble(), oldY=l["y"].toDouble();
    double best=-1e9;
    QPointF chosen(.5,oldY>.5 ? .25 : .75);
    for (double y : {.15,.25,.38,.50,.62,.75,.85}) {
        for (double x : {.26,.38,.50,.62,.74}) {
            if (std::abs(x-oldX)+std::abs(y-oldY)<.09)
                continue;
            const QRectF box(x-w/2.,y-h/2.,w,h);
            if (!QRectF(.018,.022,.964,.956).contains(box))
                continue;
            double dark=0,dark2=0,contrast=0,collision=0;
            constexpr int Nx=12, Ny=7, N=Nx*Ny;
            if (!sample.isNull()) {
                for (int j=0;j<Ny;++j)
                    for (int i=0;i<Nx;++i) {
                        const double u=(box.left()+w*(i+.5)/Nx-b.x())/b.width();
                        const double v=(box.top()+h*(j+.5)/Ny-b.y())/b.height();
                        const int sx=qBound(0,int(u*sample.width()),sample.width()-1);
                        const int sy=qBound(0,int(v*sample.height()),sample.height()-1);
                        const double shade=lightness(sample.pixel(sx,sy));
                        dark+=shade; dark2+=shade*shade;
                        contrast+=std::abs(shade-ink);
                    }
            }
            for (const auto &used : other) {
                const auto overlap=box.intersected(used);
                collision+=overlap.width()*overlap.height()/qMax(.0001,w*h);
            }
            const auto variation=std::sqrt(qMax(0.,dark2/N - dark*dark/(N*N)));
            const double score=2.*contrast/N - 1.15*variation - 2.4*collision
                               - .18*std::abs(x-.5) - .08*std::abs(y-.5);
            if (score>best) {
                best=score;
                chosen=QPointF(x,y);
            }
        }
    }
    if (best < -1e8)
        return {};
    return {{"x",chosen.x()},{"y",chosen.y()}};
}
} // namespace
Studio::Studio(QString folder) : root(folder) {
    QDir().mkpath(root);
    timer.setSingleShot(true);
    connect(&timer, &QTimer::timeout, this, &Studio::flush);
    connect(&watcher, &QFutureWatcher<Map>::finished, this, [this] {
        busy.clear();
        emit running();
        auto m = watcher.result();
        if (m.contains("error")) {
            if (failed)
                failed(m["error"].toString());
            else
                say(m["error"].toString());
        } else {
            finish(m);
            if (!m["warning"].toString().isEmpty())
                say(m["warning"].toString());
        }
    });
    refresh();
}
Studio::~Studio() {
    watcher.waitForFinished();
    flush();
}
void Studio::say(QString text) {
    notice = text;
    emit message();
}
void Studio::run(QString what, std::function<Map()> job, std::function<void(Map)> done,
                 std::function<void(QString)> onError) {
    if (!busy.isEmpty())
        return;
    busy = what;
    emit running();
    finish = done;
    failed = onError;
    watcher.setFuture(QtConcurrent::run([job] {
        try {
            return job();
        } catch (...) {
            return Map{{"error", QtUiText("Не удалось завершить операцию. Проверьте файл и память.")}};
        }
    }));
}
void Studio::refresh() {
    folders = load(root + "folders.json")["names"].toList();
    catalog.clear();
    for (auto id : QDir(root).entryList(QDir::Dirs | QDir::NoDotAndDotDot | QDir::NoSymLinks)) {
        QString dir = root + id + "/";
        Map m = load(dir + "project.json");
        if (!Project::valid(m))
            continue;
        auto slides = m.take("slides").toList();
        m.remove("assets");
        m.remove("texts");
        m["id"] = id;
        m["count"] = slides.size();
        const auto cover = slides.isEmpty() ? m.value("draft").toMap() : slides.first().toMap();
        m["cover"] = QUrl::fromLocalFile(
            dir + cover.value("image").toMap().value("file").toString() + ".256.png");
        m.remove("draft");
        m.remove("working");
        m.remove("importDrafts");
        catalog << m;
    }
    std::stable_sort(catalog.begin(), catalog.end(), [](auto a, auto b) {
        return a.toMap()["modified"].toLongLong() > b.toMap()["modified"].toLongLong();
    });
    emit refreshed();
}
void Studio::folder(QString oldName, QString name) {
    name = name.trimmed();
    if (name == "*" || name == oldName || folders.contains(name))
        return;
    auto next = folders;
    next.removeAll(oldName);
    if (!name.isEmpty())
        next << name;
    if (!oldName.isEmpty())
        for (auto v : catalog) {
            auto item = v.toMap();
            if (item["folder"] != oldName)
                continue;
            auto file = root + item["id"].toString() + "/project.json";
            auto m = load(file);
            m["folder"] = name;
            if (!Project::valid(m) || !writeMap(file, m)) {
                say(QtUiText("Не удалось переместить проект"));
                refresh();
                return;
            }
        }
    if (!writeMap(root + "folders.json", {{"names", next}}))
        say(QtUiText("Не удалось сохранить папки"));
    refresh();
}
void Studio::metadata(QString id, QString field, QVariant value) {
    if (!QStringList{"name", "folder", "done"}.contains(field) || id.contains('/') ||
        id.contains('\\') || id.contains(".."))
        return;
    auto file = root + id + "/project.json";
    auto m = load(file);
    m[field] = value;
    if (!Project::valid(m) || !writeMap(file, m))
        say(QtUiText("Ошибка сохранения проекта"));
    refresh();
}
void Studio::open(QString id) {
    if (id.contains('/') || id.contains('\\') || id.contains("..") || !flush())
        return;
    auto file = root + id + "/";
    auto m = load(file + "project.json");
    if (!Project::valid(m)) {
        say(QtUiText("Не удалось открыть проект"));
        return;
    }
    path = file;
    project = m;
    prepareExplicitSlides(project);
    selected = 0;
    clearHistory();
    emit changed();
    emit reloadText();
}
void Studio::home() {
    if (!busy.isEmpty() || !flush())
        return;
    project.clear();
    clearHistory();
    path.clear();
    selected = 0;
    emit changed();
    refresh();
}
bool Studio::flush() {
    timer.stop();
    if (!unsaved)
        return true;
    project["modified"] = QDateTime::currentMSecsSinceEpoch();
    if (!Project::valid(project) || !writeMap(path + "project.json", project)) {
        say(QtUiText("Не удалось сохранить. Проверьте диск."));
        return false;
    }
    unsaved = false;
    emit saved();
    return true;
}
void Studio::touch() {
    unsaved = true;
    emit saved();
    timer.start(360);
    emit changed();
}
void Studio::reset() {
    pending.clear();
    post.clear();
    xCaptions.clear();
    publicOrigins.clear();
    telegramCaption.clear();
    emit staged();
}
void Studio::files(QList<QUrl> urls) {
    for (auto u : urls)
        if (u.isLocalFile() && !pending.contains(u))
            pending << u;
    emit staged();
}
void Studio::reorder(int i, int to) {
    if (i < 0 || i >= pending.size())
        return;
    if (to < 0)
        pending.removeAt(i);
    else if (to < pending.size())
        pending.move(i, to);
    emit staged();
}
QString Studio::linkSource(QString input) const {
    return ImportLink::source(input);
}
void Studio::fetchLink(QString input) {
    if (!busy.isEmpty()) return;
    const auto kind = linkSource(input);
    if (kind == "telegram") return telegram(ImportLink::normalized(input));
    // X always requires activation of its own explicitly labelled button.
    if (kind == "x") return;
    if (kind == "bluesky" || kind == "mastodon" || kind == "commons") {
        if (!temp.isValid()) {
            say(QtUiText("Нет временной папки. Выберите локальные файлы."));
            return;
        }
        const auto source = ImportLink::label(kind);
        const auto rootDir = temp.path();
        run(QtUiText("Загружаем открытый пост · ") + source + "…", [input,rootDir] {
            return ImportLink::post(input,rootDir);
        }, [this,source](Map result) {
            const auto paths = result["paths"].toStringList();
            const Map origin{{"source",source},{"sourceUrl",result["sourceUrl"]},
                             {"author",result["author"]},{"license",result["license"]}};
            for (const auto &file : paths) {
                pending << QUrl::fromLocalFile(file);
                publicOrigins[file] = origin;
            }
            const auto caption = result["post"].toString();
            if (!caption.isEmpty()) {
                auto record=origin;
                record["text"]=caption;
                xCaptions << record;
                if (!post.isEmpty()) post += "\n";
                post += caption;
            }
            emit staged();
            auto summary = source + QString(QtUiText(" · В очередь добавлено: %1.")).arg(paths.size());
            if (result["previewCount"].toInt()>0)summary += QtUiText(" Для некоторых фото взята официальная уменьшенная копия.");
            emit publicPostRead(summary);
        });
        return;
    }
    if (kind.startsWith("local-")) {
        say(ImportLink::label(kind) + QtUiText(": загрузка из поста недоступна. Сохраните нужное фото и нажмите «Выбрать файлы»."));
        return;
    }
    if (kind != "image") {
        say(kind == "unsupported"
            ? QtUiText("Нужна ссылка на конкретный открытый пост или изображение. Вы также можете добавить локальные фото.")
            : QtUiText("Нужна HTTPS-ссылка без логина и пароля на публичный пост или изображение."));
        return;
    }
    if (!temp.isValid()) {
        say(QtUiText("Нет временной папки. Выберите локальные файлы."));
        return;
    }
    const auto rootDir = temp.path();
    run(QtUiText("Загрузка изображения…"), [input,rootDir] {
        return ImportLink::download(input,rootDir);
    }, [this](Map result) {
        files({QUrl::fromLocalFile(result["path"].toString())});
        emit imageRead();
    });
}
void Studio::telegram(QString link) {
    if (Media::postPath(link).isEmpty()) {
        say(QtUiText("Нужна ссылка на конкретный публичный пост: https://t.me/канал/123. Можно вместо неё добавить файлы."));
        return;
    }
    if (!temp.isValid()) {
        say(QtUiText("Нет временной папки"));
        return;
    }
    auto dir = temp.path() + "/" + QUuid::createUuid().toString(QUuid::Id128);
    QDir().mkpath(dir);
    run(
        QtUiText("Загрузка поста Telegram…"), [=] { return Media::fetch(link, dir); },
        [this](Map m) {
            for (QString f : m["paths"].toStringList())
                pending << QUrl::fromLocalFile(f);
            if (!telegramCaption.isEmpty()) telegramCaption += "\n";
            telegramCaption += m["post"].toString();
            if (!post.isEmpty())
                post += "\n";
            post += m["post"].toString();
            emit staged();
            emit telegramRead();
        });
}
void Studio::importX(QString link) {
    const auto id = XPost::statusId(ImportLink::normalized(link));
    if (id.isEmpty()) {
        say(QtUiText("Нужна HTTPS-ссылка на один открытый пост X или Twitter. Можно выбрать файлы."));
        return;
    }
    if (!temp.isValid()) {
        say(QtUiText("Нет временной папки. Выберите локальные файлы."));
        return;
    }
    const auto rootDir = temp.path();
    run(QtUiText("Проверяем открытый пост X · FxEmbed…"), [this, id, rootDir] {
        return XPost::fetch(id, rootDir, [this] {
            QMetaObject::invokeMethod(this, [this] {
                if (!busy.startsWith(QtUiText("Проверяем открытый пост X"))) return;
                busy = QtUiText("FxEmbed не ответил корректно. Пробуем vxTwitter…");
                emit running();
            }, Qt::QueuedConnection);
        });
    }, [this](Map result) {
        auto files = result["paths"].toStringList();
        for (auto file : files) pending << QUrl::fromLocalFile(file);
        auto caption = result["post"].toString();
        if (!caption.isEmpty()) {
            xCaptions << Map{{"source", "X"}, {"text", caption}};
            if (!post.isEmpty()) post += "\n";
            post += caption;
        }
        emit staged();
        const auto prior = result["previous"].toString();
        emit xRead((prior.isEmpty() ? QString() : prior + ". ") + result["source"].toString()
                   + QString(QtUiText(" · В очередь добавлено фото: %1.")).arg(files.size()));
    });
}
void Studio::commit(QString title, bool ocr, bool separate) {
    if (pending.isEmpty() && (project.isEmpty() || post.isEmpty())) {
        say(QtUiText("Добавьте хотя бы один фон"));
        return;
    }
    bool creating = project.isEmpty();
    QString dir = creating ? root + QUuid::createUuid().toString(QUuid::Id128) + "/" : path;
    QStringList paths;
    for (auto u : pending)
        paths << u.toUrl().toLocalFile();
    QString copy = xCaptions.isEmpty() ? post : telegramCaption;
    run(
        separate ? QtUiText("Распознаём надписи…") : ocr ? QtUiText("Импорт и OCR • по одной картинке…") : QtUiText("Подготовка превью…"),
        [=] {
            return Media::ingest(paths, dir, copy, ocr, separate, [=](int i,int count){
                const auto phase=separate ? QtUiText("OCR и очистка") : ocr ? QtUiText("Импорт и OCR") : QtUiText("Импорт");
                QMetaObject::invokeMethod(this, [this,phase,i,count]{
                    if (busy.isEmpty()) return;
                    busy=QString(QtUiText("%1  ·  Фото %2 из %3")).arg(phase).arg(i).arg(count);
                    emit running();
                },Qt::QueuedConnection);
            });
        },
        [=](Map result) {
            if (creating) {
                project =
                    Project::make(title.trimmed().isEmpty() ? "Новая карусель" : title.trimmed());
                path = dir;
                project["separateText"] = separate;
                selected = 0;
            }
            if (!creating)
                remember();
            auto a = result["assets"].toList();
            for (qsizetype i=0; i<a.size() && i<paths.size(); ++i) {
                const auto origin=publicOrigins.value(paths[i]);
                if (!origin.isValid()) continue;
                auto asset=a[i].toMap();
                asset["origin"]=origin;
                a[i]=asset;
            }
            project["assets"] = project["assets"].toList() + a;
            project["texts"] = project["texts"].toList() + xCaptions + result["texts"].toList();
            const auto importedDrafts=result.value("slides").toList();
            project["importDrafts"]=project.value("importDrafts").toList()+importedDrafts;
            if (creating) {
                project["explicitSlides"]=true;
                project["current"]=-1;
                project["draft"]=importedDrafts.value(0);
            }
            touch();
            flush();
            reset();
            emit imported();
            emit reloadText();
        });
}
Map Studio::slide() const {
    const auto index=project.value("current",-1).toInt();
    if (index < 0) return project.value("draft").toMap();
    const auto s=project.value("slides").toList().value(index).toMap();
    return project.value("working").toMap().value(s.value("slideId").toString(),s).toMap();
}
bool Studio::slideDirty() const {
    const auto i=project.value("current",-1).toInt();
    if (i<0) return false;
    const auto id=project.value("slides").toList().value(i).toMap().value("slideId").toString();
    return !id.isEmpty() && project.value("working").toMap().contains(id);
}
void Studio::choose(int i) {
    if (!busy.isEmpty() || project.isEmpty() || i < -1 ||
        i >= project.value("slides").toList().size() || i==project.value("current").toInt())
        return;
    group.clear();
    project["current"] = i;
    selected = 0;
    splitHistory();
    touch();
    emit reloadText();
}
void Studio::saveSlide(bool asNew) {
    const auto current=project.value("current",-1).toInt();
    if (!busy.isEmpty() || slide().isEmpty() || (!asNew && (current<0 || !slideDirty()))) return;
    auto saved=project.value("slides").toList();
    auto working=project.value("working").toMap();
    auto composition=slide();
    remember();
    if (asNew) {
        // The working copy is now saved in its own slide. Opening the old
        // slide again shows its last saved composition, not the moved edit.
        if (current>=0) working.remove(composition.value("slideId").toString());
        composition["slideId"]=slideId();
        saved << composition;
        project["current"]=int(saved.size()-1);
    } else {
        working.remove(composition.value("slideId").toString());
        saved[current]=composition;
    }
    project["slides"]=saved;
    project["working"]=working;
    splitHistory();
    touch();
    flush();
}
void Studio::reorderSlide(int from,int to) {
    auto slides=project.value("slides").toList();
    if (!busy.isEmpty() || from<0 || to<0 || from>=slides.size() || to>=slides.size() || from==to) return;
    remember();
    const int current=project.value("current",-1).toInt();
    int next=current;
    if (current==from) next=to;
    else if (from<current && current<=to) --next;
    else if (to<=current && current<from) ++next;
    slides.move(from,to);
    project["slides"]=slides;
    project["current"]=next;
    touch();
}
void Studio::reorderLayer(int from, int to) {
    auto s = slide();
    auto layers = s["layers"].toList();
    if (!busy.isEmpty() || project.isEmpty() || from < 0 || to < 0 ||
        from >= layers.size() || to >= layers.size() || from == to) return;
    remember();
    const auto newIndex = [=](int index) {
        if (index == from) return to;
        if (from < index && index <= to) return index - 1;
        if (to <= index && index < from) return index + 1;
        return index;
    };
    selected = newIndex(selected);
    for (auto &entry : group) entry = newIndex(entry.toInt());
    layers.move(from, to);
    s["layers"] = layers;
    replace(s);
    emit reloadText();
}
void Studio::toggleLayerAt(int index) {
    auto s = slide();
    auto layers = s["layers"].toList();
    if (!busy.isEmpty() || project.isEmpty() || index < 0 || index >= layers.size()) return;
    remember();
    auto layer = layers[index].toMap();
    if (layer.value("hidden").toBool()) layer.remove("hidden");
    else {
        layer["hidden"] = true;
        group.removeAll(index);
        if (!group.isEmpty() && selected == index) selected = group.last().toInt();
        if (group.size() <= 1) group.clear();
    }
    layers[index] = layer;
    s["layers"] = layers;
    replace(s);
    emit reloadText();
}
void Studio::setAllLayersHidden(bool hidden) {
    if (!busy.isEmpty() || project.isEmpty()) return;
    auto composition = slide();
    auto layers = composition["layers"].toList();
    bool changedAny = false;
    for (auto &entry : layers) {
        auto layer = entry.toMap();
        if (layer.value("hidden").toBool() == hidden) continue;
        if (hidden) layer["hidden"] = true;
        else layer.remove("hidden");
        entry = layer;
        changedAny = true;
    }
    if (!changedAny) return;
    remember();
    if (hidden) group.clear();
    composition["layers"] = layers;
    replace(composition);
    emit reloadText();
}
void Studio::selectVisibleLayers() {
    if (!busy.isEmpty() || project.isEmpty()) return;
    const auto layers = slide()["layers"].toList();
    List next;
    for (int i = 0; i < layers.size(); ++i) {
        const auto layer = layers[i].toMap();
        if (!layer.value("hidden").toBool() && !layer.value("text").toString().trimmed().isEmpty())
            next << i;
    }
    if (next.isEmpty()) return;
    if (!next.contains(selected)) selected = next.last().toInt();
    group = next.size() > 1 ? next : List{};
    splitHistory();
    emit changed();
    emit reloadText();
}
void Studio::select(int i) {
    if (i < 0 || i >= slide()["layers"].toList().size())
        return;
    selected = i;
    group.clear();
    splitHistory();
    emit changed();
    emit reloadText();
}
void Studio::mark(int index, bool toggle, bool dragging) {
    const auto ls=slide()["layers"].toList();
    if (index<0 || index>=ls.size()) return;
    auto editable=[&](int i) {
        const auto l=ls[i].toMap();
        return !l["hidden"].toBool() && !l["text"].toString().isEmpty();
    };
    if (toggle && editable(selected) && editable(index)) {
        auto marked=selection();
        if (!marked.contains(index)) {
            marked << index;
            selected=index;
        } else if (marked.size()>1) {
            marked.removeAll(index);
            if (selected==index) selected=marked.last().toInt();
        }
        group=marked.size()>1 ? marked : List{};
    } else if (dragging && group.contains(index)) {
        selected=index;
    } else {
        select(index);
        return;
    }
    splitHistory();
    emit changed();
    emit reloadText();
}
void Studio::transfer(QString op) {
    if (project.isEmpty() || !busy.isEmpty()) return;
    auto s=slide();
    auto ls=s["layers"].toList();
    if (op=="paste") {
        if (clipboard.isEmpty()) return;
        remember();
        group.clear();
        if (ls.size()==1 && ls.first().toMap()["text"].toString().isEmpty()) ls.clear();
        for (auto layer : clipboard) {
            group << int(ls.size());
            ls << layer;
        }
        selected=group.first().toInt();
        if (group.size()==1) group.clear();
    } else if (op=="copy" || op=="cut") {
        const auto marked=selection();
        List items, others;
        for(int i=0;i<ls.size();++i) {
            if(marked.contains(i) && !ls[i].toMap()["text"].toString().isEmpty()) items << ls[i];
            else others << ls[i];
        }
        if (items.isEmpty()) return;
        clipboard=items;
        if(op=="copy") {
            emit changed();
            return;
        }
        remember();
        ls=others.isEmpty()?List{Project::layer()}:others;
        group.clear();
        selected=qMin(selected,int(ls.size()-1));
    } else return;
    s["layers"]=ls;
    replace(s);
    emit reloadText();
}
void Studio::splitHistory() {
    mergeKey.clear();
    mergeTime.invalidate();
}
void Studio::clearHistory() {
    group.clear();
    clipboard.clear();
    recentOcr.clear();
    past.clear();
    future.clear();
    splitHistory();
}
void Studio::remember(QString key) {
    if (project.isEmpty())
        return;
    if (key.isEmpty() || key != mergeKey || !mergeTime.isValid() || mergeTime.elapsed() > 750) {
        past.append({project, selected, group});
        if (past.size() > 32)
            past.removeFirst();
    }
    future.clear();
    mergeKey = key;
    mergeTime.start();
}
void Studio::changeHistory(bool redo) {
    if (!busy.isEmpty() || project.isEmpty())
        return;
    auto &from = redo ? future : past;
    auto &to = redo ? past : future;
    if (from.isEmpty())
        return;
    to.append({project, selected, group});
    const auto entry = from.takeLast();
    project = entry.project;
    selected = entry.selected;
    group = entry.group;
    splitHistory();
    touch();
    emit reloadText();
}
QRectF Studio::layerFrame(int i) const {
    const auto s = slide();
    const auto a = s["image"].toMap();
    const auto layers = s["layers"].toList();
    const double w = a["w"].toDouble(), h = a["h"].toDouble();
    if (i < 0 || i >= layers.size() || w <= 0 || h <= 0)
        return {};
    const auto l = layers.at(i).toMap();
    if (l.value("hidden").toBool() || l.value("text").toString().trimmed().isEmpty())
        return {};
    const auto b = Project::textRect(l, h / w);
    const double denom = 1000. * h / w;
    return {b.x()/1000., b.y()/denom, b.width()/1000., b.height()/denom};
}
int Studio::layerAt(double x, double y) const {
    const auto layers = slide()["layers"].toList();
    for (int i = layers.size()-1; i >= 0; --i) {
        auto b = layerFrame(i);
        if (!b.isEmpty() && b.contains(x,y))
            return i;
    }
    return -1;
}
void Studio::replace(Map s) {
    const int index=project.value("current",-1).toInt();
    if (index<0) project["draft"]=s;
    else {
        const auto saved=project.value("slides").toList().value(index).toMap();
        const auto id=saved.value("slideId").toString();
        auto working=project.value("working").toMap();
        if (s==saved) working.remove(id);
        else working[id]=s;
        project["working"]=working;
    }
    touch();
}
void Studio::apply(Map changes) {
    auto s = slide();
    auto ls = s["layers"].toList();
    if (selected < 0 || selected >= ls.size() || changes.isEmpty())
        return;
    auto l = ls[selected].toMap();
    const auto before = l;
    l.insert(changes);
    if (before == l)
        return;
    const auto key = changes.size() == 1 ? changes.firstKey()
                    : changes.size() == 2 && changes.contains("x") && changes.contains("y")
                        ? QStringLiteral("move") : QString();
    remember(key);
    if (changes.contains("text")) group.clear();
    ls[selected] = l;
    s["layers"] = ls;
    replace(s);
}
void Studio::changeBg(int i, bool keepFrame) {
    auto a = project["assets"].toList();
    if (i < 0 || i >= a.size())
        return;
    auto s = slide();
    if (s.isEmpty() || s["image"] == a[i])
        return;
    remember();
    s["image"] = a[i];
    if (!keepFrame) {
        s["dx"] = 0.;
        s["dy"] = 0.;
        s["zoom"] = 1.;
    }
    replace(s);
}
void Studio::background(double zoom, double dx, double dy) {
    auto s = slide();
    if (s.isEmpty())
        return;
    const auto before = s;
    double z = qBound(1., zoom, 5.), bound = (z - 1) / 2;
    s["zoom"] = z;
    s["dx"] = qBound(-bound, dx, bound);
    s["dy"] = qBound(-bound, dy, bound);
    if (s == before)
        return;
    remember("background");
    replace(s);
}
Map Studio::move(int i, double x, double y, bool snap) {
    const auto s = slide();
    const auto layers = s["layers"].toList();
    if (s.isEmpty() || i >= layers.size() ||
        (i >= 0 && layers.at(i).toMap().value("hidden").toBool()))
        return {{"gx",-1}, {"gy",-1}};
    if (i>=0 && group.size()>1 && group.contains(i)) {
        auto moved=s;
        auto items=layers;
        // Snap the leading layer to the page and non-selected neighbours only.
        for (const auto &value : group) {
            const int j=value.toInt();
            if (i==j) continue;
            auto l=items[j].toMap();
            l["hidden"]=true;
            items[j]=l;
        }
        moved["layers"]=items;
        auto p=Project::move(moved,i,x,y,snap);
        const auto start=layers[i].toMap();
        double dx=p["x"].toDouble()-start["x"].toDouble();
        double dy=p["y"].toDouble()-start["y"].toDouble();
        for (const auto &value : group) {
            const auto l=layers[value.toInt()].toMap();
            double a=l["x"].toDouble(), b=l["y"].toDouble();
            dx=qBound(-a,dx,1.-a);
            dy=qBound(-b,dy,1.-b);
        }
        if (dx==0 && dy==0) return p;
        for (const auto &value : group) {
            const int j=value.toInt();
            auto l=layers[j].toMap();
            l["x"]=l["x"].toDouble()+dx;
            l["y"]=l["y"].toDouble()+dy;
            items[j]=l;
        }
        remember("moveGroup");
        moved["layers"]=items;
        replace(moved);
        return p;
    }
    auto p = Project::move(s, i, x, y, snap);
    if (i < 0)
        background(slide()["zoom"].toDouble(), p["x"].toDouble() - .5, p["y"].toDouble() - .5);
    else
        apply({{"x", p["x"]}, {"y", p["y"]}});
    return p;
}
void Studio::addText(Map t) {
    if (t["text"].toString().trimmed().isEmpty()) {
        say(QtUiText("Пустой текст"));
        return;
    }
    remember();
    auto list = project["texts"].toList();
    list.prepend(t);
    project["texts"] = list;
    touch();
    say(QtUiText("Добавлено в «Тексты»"));
}
void Studio::action(QString op, int i) {
    if (op == "undo" || op == "redo") {
        changeHistory(op == "redo");
        return;
    }
    auto s = slide();
    auto ls = s["layers"].toList();
    auto l = ls.value(selected).toMap();
    if (op == "saveText")
        addText({{"source", "Вручную"}, {"text", l["text"]}});
    if (op == "paste") {
        splitHistory();
        apply({{"text", project["texts"].toList().value(i).toMap()["text"]}});
        splitHistory();
        emit reloadText();
    }
    if (op == "addDraft") {
        const auto text = project["texts"].toList().value(i).toMap()["text"].toString();
        if (text.trimmed().isEmpty())
            return;
        remember();
        group.clear();
        auto n = Project::layer();
        n["text"] = text;
        n["y"] = .50;
        ls << n;
        selected = ls.size() - 1;
        s["layers"] = ls;
        replace(s);
        emit reloadText();
    }
    if (op == "texts" || op == "assets") {
        auto list = project[op].toList();
        if (i >= 0 && i < list.size()) {
            remember();
            list.removeAt(i);
            project[op] = list;
            touch();
        }
    }
    if (op == "add" || op == "remove") {
        if (op == "remove" && ls.size() <= 1)
            return;
        remember();
        group.clear();
        if (op == "add") {
            auto n = Project::layer();
            n["y"] = .65;
            ls << n;
            selected = ls.size() - 1;
        } else if (ls.size() > 1) {
            ls.removeAt(selected);
            selected = qMin(selected, int(ls.size() - 1));
        }
        s["layers"] = ls;
        replace(s);
        emit reloadText();
    }
    if (op == "shiftLayer") { reorderLayer(selected, selected + qBound(-1, i, 1)); return; }
    if (op == "toggleLayer") { toggleLayerAt(selected); return; }
    if (op == "duplicateLayer") {
        if (selected < 0 || selected >= ls.size()) return;
        remember();
        group.clear();
        ls.insert(selected + 1, l);
        ++selected;
        s["layers"] = ls;
        replace(s);
        emit reloadText();
        return;
    }
    if (op == "auto") {
        if (l.value("hidden").toBool() || l["text"].toString().trimmed().isEmpty())
            return;
        const auto thumb=s["image"].toMap()["file"].toString();
        QImage sample(path+thumb+".256.png");
        QList<QRectF> other;
        for (int j=0;j<ls.size();++j)
            if (j != selected) {
                const auto rect=layerFrame(j);
                if (!rect.isEmpty())
                    other << rect;
            }
        const auto proposal=proposeTextPosition(s,l,other,sample);
        if (proposal.isEmpty()) {
            say(QtUiText("Слой не помещается с полями. Уменьшите размер или ширину."));
            return;
        }
        splitHistory();
        apply(proposal);
        splitHistory();
    }
    if (op == "copy") { saveSlide(true); return; }
    if (op == "blank") { choose(-1); return; }
    if (op == "shift") { const int from=project.value("current",-1).toInt(); reorderSlide(from,from+i); return; }
    if (op == "delete") {
        auto slides = project.value("slides").toList();
        const int index = project.value("current",-1).toInt();
        if (!busy.isEmpty() || index < 0 || index >= slides.size()) return;
        remember();
        auto working=project.value("working").toMap();
        working.remove(slides.at(index).toMap().value("slideId").toString());
        slides.removeAt(index);
        project["slides"] = slides;
        project["working"] = working;
        project["current"] = qMin(index,int(slides.size())-1);
        selected=0;
        group.clear();
        splitHistory();
        touch();
        emit reloadText();
    }
    if (op == "useImportDraft") {
        const auto list=project.value("importDrafts").toList();
        if (i<0 || i>=list.size()) return;
        remember();
        project["draft"]=list.at(i);
        project["current"]=-1;
        selected=0;
        group.clear();
        splitHistory();
        touch();
        emit reloadText();
    }
}
void Studio::area(QRectF rect, bool heal, bool original) {
    if (!busy.isEmpty() || project.isEmpty())
        return;
    recentOcr.clear();
    auto dir = path;
    auto a = slide()["image"].toMap();
    if (original) {
        if (heal) return;
        const auto key=a.value("original").toString();
        for(auto v:project.value("assets").toList())
            if(v.toMap()["file"].toString()==key) { a=v.toMap(); break; }
        if(a["file"].toString()!=key) { say(QtUiText("Оригинал недоступен.")); return; }
    }
    run(
        heal ? QtUiText("Восстановление…") : QtUiText("Распознавание области…"),
        [=] { return Media::region(dir, a, rect, heal); },
        [=](Map m) {
            if (!heal) {
                recentOcr = m;
                emit ocrReady(m["text"].toString());
                return;
            }
            remember();
            auto assets = project["assets"].toList();
            assets << m;
            project["assets"] = assets;
            auto s = slide();
            s["image"] = m;
            replace(s);
            say(QtUiText("Создана отдельная копия фона"));
        });
}
void Studio::finishOcr(QString text) {
    if (!recentOcr.isEmpty() && !project.isEmpty() && !text.trimmed().isEmpty()) {
        auto approved = recentOcr;
        approved["text"] = text.trimmed();
        if (approved["text"] != recentOcr["text"])
            approved.remove("words");
        addText(approved);
    }
    recentOcr.clear();
}
void Studio::output(QUrl url, bool all) {
    auto dir = path;
    auto slides = project["slides"].toList();
    auto dest = url.toLocalFile();
    int i = all ? -1 : project.value("current",-1).toInt();
    if (slides.isEmpty() || (!all && i<0)) {
        emit exportFailed(QtUiText("Сначала нажмите «Сохранить как новый» в панели «Слайды»."),all);
        return;
    }
    run(
        QtUiText("Экспорт PNG…"), [=] { return Media::exportSlides(dir, slides, dest, i); },
        [this](Map m) {
            emit exported(QUrl::fromLocalFile(m["path"].toString()), m["count"].toInt());
        },
        [this, all](QString reason) { emit exportFailed(reason, all); });
}

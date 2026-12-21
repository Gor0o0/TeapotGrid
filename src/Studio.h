#pragma once
#include "Media.h"
#include <QFutureWatcher>
#include <QElapsedTimer>
#include <QTemporaryDir>
#include <QTimer>
#include <QUrl>

class Studio : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList catalog MEMBER catalog NOTIFY refreshed)
    Q_PROPERTY(QVariantList folders MEMBER folders NOTIFY refreshed)
    Q_PROPERTY(QVariantMap project MEMBER project NOTIFY changed)
    Q_PROPERTY(QVariantList pending MEMBER pending NOTIFY staged)
    Q_PROPERTY(QString post MEMBER post NOTIFY staged)
    Q_PROPERTY(QString busy MEMBER busy NOTIFY running)
    Q_PROPERTY(QString notice MEMBER notice NOTIFY message)
    Q_PROPERTY(QString base READ base NOTIFY changed)
    Q_PROPERTY(QVariantList selection READ selection NOTIFY changed)
    Q_PROPERTY(bool canPaste READ canPaste NOTIFY changed)
    Q_PROPERTY(int selected MEMBER selected NOTIFY changed)
    Q_PROPERTY(bool dirty READ dirty NOTIFY saved)
    Q_PROPERTY(QVariantMap composition READ slide NOTIFY changed)
    Q_PROPERTY(bool slideDirty READ slideDirty NOTIFY changed)
    Q_PROPERTY(int editedSlides READ editedSlides NOTIFY changed)
    Q_PROPERTY(bool undoable READ undoable NOTIFY changed)
    Q_PROPERTY(bool redoable READ redoable NOTIFY changed)
  public:
    explicit Studio(QString root);
    ~Studio();
    List catalog, folders, pending;
    QString root, path, post, busy, notice;
    Map project;
    int selected = 0;
    List selection() const { return group.isEmpty()?List{selected}:group; }
    bool canPaste() const { return !clipboard.isEmpty(); }
    Q_INVOKABLE void mark(int index, bool toggle, bool dragging = false);
    Q_INVOKABLE void transfer(QString operation);
    bool dirty() const { return unsaved; }
    bool undoable() const { return !past.isEmpty(); }
    bool redoable() const { return !future.isEmpty(); }
    QString base() const { return QUrl::fromLocalFile(path).toString(); }
    Map slide() const;
    bool slideDirty() const;
    int editedSlides() const { return project.value("working").toMap().size(); }
    Q_INVOKABLE void saveSlide(bool asNew);
    Q_INVOKABLE void reorderSlide(int from, int to);
    Q_INVOKABLE void reorderLayer(int from, int to);
    Q_INVOKABLE void toggleLayerAt(int index);
    Q_INVOKABLE void setAllLayersHidden(bool hidden);
    Q_INVOKABLE void selectVisibleLayers();
    Q_INVOKABLE void refresh();
    Q_INVOKABLE void folder(QString oldName, QString name);
    Q_INVOKABLE void metadata(QString id, QString field, QVariant value);
    Q_INVOKABLE void open(QString id);
    Q_INVOKABLE void home();
    Q_INVOKABLE bool flush();
    Q_INVOKABLE void reset();
    Q_INVOKABLE void files(QList<QUrl> urls);
    Q_INVOKABLE void reorder(int i, int to);
    Q_INVOKABLE void importX(QString link);
    Q_INVOKABLE QString linkSource(QString input) const;
    Q_INVOKABLE void fetchLink(QString input);
    Q_INVOKABLE void telegram(QString link);
    Q_INVOKABLE void commit(QString title, bool ocr, bool separate = false);
    Q_INVOKABLE void choose(int i);
    Q_INVOKABLE void select(int i);
    Q_INVOKABLE void splitHistory();
    Q_INVOKABLE QRectF layerFrame(int i) const;
    Q_INVOKABLE int layerAt(double x, double y) const;
    Q_INVOKABLE void apply(QVariantMap changes);
    Q_INVOKABLE void changeBg(int i, bool keepFrame = false);
    Q_INVOKABLE void background(double zoom, double dx, double dy);
    Q_INVOKABLE QVariantMap move(int i, double x, double y, bool snap);
    Q_INVOKABLE void action(QString op, int i = 0);
    Q_INVOKABLE void area(QRectF rect, bool heal, bool original = false);
    Q_INVOKABLE void finishOcr(QString text);
    Q_INVOKABLE void output(QUrl dir, bool all);
    Q_INVOKABLE void say(QString text);
  signals:
    void refreshed();
    void changed();
    void staged();
    void running();
    void message();
    void saved();
    void imported();
    void imageRead();
    void publicPostRead(QString summary);
    void telegramRead();
    void xRead(QString summary);
    void ocrReady(QString text);
    void exported(QUrl folder, int count);
    void exportFailed(QString reason, bool all);
    void reloadText();

  private:
    List group, clipboard;
    struct Edit { Map project; int selected; List group; };
    QList<Edit> past, future;
    QString mergeKey;
    QElapsedTimer mergeTime;
    void remember(QString key = {});
    void clearHistory();
    void changeHistory(bool redo);
    QTimer timer;
    Map recentOcr;
    QTemporaryDir temp;
    List xCaptions;
    Map publicOrigins;
    QString telegramCaption;
    bool unsaved = false;
    QFutureWatcher<Map> watcher;
    std::function<void(Map)> finish;
    std::function<void(QString)> failed;
    void run(QString what, std::function<Map()> job, std::function<void(Map)> done,
             std::function<void(QString)> onError = {});
    void touch();
    void replace(Map s);
    void addText(Map t);
};

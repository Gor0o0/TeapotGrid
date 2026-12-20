#pragma once
#include "Project.h"
#include <QHostAddress>
#include <QUrl>

namespace ImportLink {
// Pure URL inspection. The UI can call this on every keystroke.
QString source(const QString &input);
QString normalized(const QString &input);
bool publicIPv4(const QHostAddress &address);
QString label(const QString &kind);
Map post(const QString &input, const QString &root);
Map download(const QString &input, const QString &root);
}

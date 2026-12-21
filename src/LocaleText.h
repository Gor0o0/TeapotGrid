#pragma once
#include <QCoreApplication>

inline QString QtUiText(const char *source) {
    return QCoreApplication::translate("TeapotRuntime", source);
}

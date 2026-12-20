#pragma once
#include "Project.h"
#include <functional>
namespace XPost {
QString statusId(const QString &input);
Map fetch(const QString &id, const QString &root, std::function<void()> switching);
}

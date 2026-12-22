#pragma once

#include <QString>

// "Katate-dori (Ai-hanmi)", as technique.js writes it on the pages.
inline QString withExtra(const QString &name, const QString &extra)
{
    return extra.isEmpty() || name.isEmpty() ? name : QStringLiteral("%1 (%2)").arg(name, extra);
}

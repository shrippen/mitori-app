#pragma once

#include <QStringList>
#include <QVariantList>

// The search behind Programme::suggest(): of the techniques `rows` (as Programme::search() has
// them) those `text` names, best first, at most `limit`, without the ids in `without`; those of
// the discipline `chosen` come first.
QVariantList suggestTechniques(const QVariantList &rows, const QString &text, const QString &chosen, int limit,
                               const QStringList &without);

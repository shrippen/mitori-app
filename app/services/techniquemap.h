#pragma once

#include <QList>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

// The grids of Programme::techniqueMap() (there what they hold) from the rows of the grades they
// cover.
namespace TechniqueMap {

// A grade's name and its rows as Programme::entries() has them.
struct Grade {
    QString name;
    QVariantList rows;
};

// A grid per group title with attacks, in the order of the discipline's `groups`.
QVariantList matrices(const QList<Grade> &grades, const QVariantList &groups);
// Shinki Toho: one grid of the Ô-dachi forms.
QVariantList forms(const QList<Grade> &grades, const QVariantMap &discipline);

} // namespace TechniqueMap

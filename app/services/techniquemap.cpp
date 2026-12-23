#include "techniquemap.h"

#include <QHash>
#include <QSet>
#include <QStringList>

#include <algorithm>

namespace {

// A place on the technique map: every entry there, the first one's row and grade, and the grades
// of all of them (5. Kyu, 4. Kyu for Ikkyo and its variant ura).
struct MapCell
{
    QStringList ids;
    QVariantMap entry;
    QString gradeName;
    QStringList gradeNames;

    QVariantMap toMap() const
    {
        return {{QStringLiteral("ids"), ids}, {QStringLiteral("entry"), entry}, {QStringLiteral("gradeName"), gradeName},
                {QStringLiteral("gradeNames"), gradeNames}};
    }
};

// One grid of the technique map while it is collected: techniques (rows) by name and attacks
// (columns) by name and addition, each in order of appearance.
//
//               Katate-dori  Shomen-uchi …     columns: "Katate-dori|Gyaku-hanmi" …
//   Ikkyo          [k5]         [k4]
//   Irimi-nage     [k5]          —             — : no entry, an empty cell
struct MapGrid
{
    QString title;
    QString jp;
    QStringList columns;
    QVariantList columnInfo;
    QStringList rows;
    QStringList rowJp;
    QHash<QString, MapCell> cells;      // by "row\ncolumn"

    void add(const QVariantMap &entry, const QString &gradeName)
    {
        const QString attack = entry.value(QStringLiteral("attack")).toString();
        const QString extra = entry.value(QStringLiteral("attackExtra")).toString();
        const QString column = attack + QLatin1Char('|') + extra;
        if (!columns.contains(column)) {
            columns << column;
            columnInfo << QVariantMap{{QStringLiteral("title"), attack},
                                      {QStringLiteral("extra"), extra},
                                      {QStringLiteral("jp"), entry.value(QStringLiteral("attackJp"))}};
        }

        const QString technique = entry.value(QStringLiteral("title")).toString();
        if (!rows.contains(technique)) {
            rows << technique;
            rowJp << entry.value(QStringLiteral("jp")).toString();
        }

        // The first entry stands for the place (its sheet opens); later ones are variants or
        // the same in a higher grade.
        MapCell &cell = cells[technique + QLatin1Char('\n') + column];
        if (cell.ids.isEmpty()) {
            cell.entry = entry;
            cell.gradeName = gradeName;
        }
        cell.ids << entry.value(QStringLiteral("id")).toString();
        if (!cell.gradeNames.contains(gradeName)) {
            cell.gradeNames << gradeName;
        }
    }

    QVariantMap toMap() const
    {
        QVariantList rowList;
        for (qsizetype r = 0; r < rows.size(); ++r) {
            QVariantList rowCells;
            for (const QString &column : columns) {
                const auto it = cells.constFind(rows.at(r) + QLatin1Char('\n') + column);
                rowCells << (it == cells.cend() ? QVariantMap() : it->toMap());
            }
            rowList << QVariantMap{{QStringLiteral("title"), rows.at(r)},
                                   {QStringLiteral("jp"), rowJp.at(r)},
                                   {QStringLiteral("cells"), rowCells}};
        }
        return {{QStringLiteral("kind"), QStringLiteral("matrix")}, {QStringLiteral("title"), title},
                {QStringLiteral("jp"), jp}, {QStringLiteral("columns"), columnInfo}, {QStringLiteral("rows"), rowList}};
    }
};

} // namespace

QVariantList TechniqueMap::matrices(const QList<Grade> &grades, const QVariantList &groups)
{
    // Every technique with an attack, in programme order, into the grid of its group's title.
    QList<MapGrid> grids;
    QHash<QString, qsizetype> gridByTitle;
    for (const Grade &grade : grades) {
        QVariantMap group;
        for (const QVariant &e : grade.rows) {
            const QVariantMap row = e.toMap();
            const QString kind = row.value(QStringLiteral("kind")).toString();
            if (kind == QLatin1String("group")) {
                group = row;
                continue;
            }
            if (kind != QLatin1String("entry") || row.value(QStringLiteral("attack")).toString().isEmpty()) {
                continue;
            }

            const QString title = group.value(QStringLiteral("title")).toString();
            if (!gridByTitle.contains(title)) {
                gridByTitle.insert(title, grids.size());
                grids.append(MapGrid{title, group.value(QStringLiteral("jp")).toString(), {}, {}, {}, {}, {}});
            }
            grids[gridByTitle.value(title)].add(row, grade.name);
        }
    }

    // In the order of the discipline's groups: a title comes where its first group stands
    // (Daitoryu's "Zatori · Yoko-seme" of the kyu grades before "Sonstige Techniken", which came
    // first in a dan grade).
    QStringList order;
    for (const QVariant &g : groups) {
        const QString title = g.toMap().value(QStringLiteral("titel")).toString();
        if (!order.contains(title)) {
            order << title;
        }
    }
    std::stable_sort(grids.begin(), grids.end(), [&order](const MapGrid &a, const MapGrid &b) {
        return order.indexOf(a.title) < order.indexOf(b.title);
    });

    QVariantList result;
    for (const MapGrid &grid : grids) {
        result << grid.toMap();
    }
    return result;
}

QVariantList TechniqueMap::forms(const QList<Grade> &grades, const QVariantMap &discipline)
{
    QSet<QString> formIds;
    for (const QVariant &o : discipline.value(QStringLiteral("odachi")).toList()) {
        formIds.insert(o.toMap().value(QStringLiteral("id")).toString());
    }

    // The Ô-dachi forms of each grade, in order.
    QVariantList cells;
    for (const Grade &grade : grades) {
        for (const QVariant &e : grade.rows) {
            const QVariantMap row = e.toMap();
            const QString id = row.value(QStringLiteral("id")).toString();
            if (row.value(QStringLiteral("kind")) != QLatin1String("entry") || !formIds.contains(id)) {
                continue;
            }
            cells << MapCell{{id}, row, grade.name, {grade.name}}.toMap();
        }
    }
    if (cells.isEmpty()) {
        return {};
    }

    const QVariantMap section = discipline.value(QStringLiteral("abschnitte")).toMap().value(QStringLiteral("odachi")).toMap();
    const int last = cells.last().toMap().value(QStringLiteral("entry")).toMap().value(QStringLiteral("nr")).toInt();
    const QVariantMap grid{{QStringLiteral("kind"), QStringLiteral("forms")},
                           {QStringLiteral("title"), QStringLiteral("%1 1–%2").arg(section.value(QStringLiteral("name")).toString()).arg(last)},
                           {QStringLiteral("jp"), section.value(QStringLiteral("kanji")).toString()},
                           {QStringLiteral("cells"), cells}};
    return {grid};
}

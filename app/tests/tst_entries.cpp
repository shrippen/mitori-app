#include <QTest>

#include "catalog.h"
#include "programme.h"

// Programme::entry() against the lists (tst_programme.cpp is at its size limit).
class TstEntries : public QObject
{
    Q_OBJECT

private slots:
    // Every row with an id, also theory and introductions, is found by it, with its discipline and grade.
    void findsEveryRow()
    {
        const Programme programme;
        QStringList kinds;
        QSet<QString> seen;
        for (const QVariant &d : programme.disciplines()) {
            const QVariantMap discipline = d.toMap();
            const QString disciplineId = discipline.value(QStringLiteral("id")).toString();
            for (const QVariant &g : discipline.value(QStringLiteral("grade")).toList()) {
                const QString grade = g.toMap().value(QStringLiteral("id")).toString();
                for (const QVariant &r : programme.entries(disciplineId, grade)) {
                    const QVariantMap row = r.toMap();
                    const QString id = row.value(QStringLiteral("id")).toString();
                    if (id.isEmpty() || seen.contains(id)) {
                        continue;
                    }
                    seen.insert(id);
                    kinds << row.value(QStringLiteral("kind")).toString();

                    // The first place of an id stands for it.
                    QVariantMap expected = row;
                    expected[QStringLiteral("discipline")] = disciplineId;
                    expected[QStringLiteral("disciplineName")] = discipline.value(QStringLiteral("kurzname"));
                    expected[QStringLiteral("grade")] = grade;
                    QCOMPARE(programme.entry(id), expected);
                }
            }
        }
        QVERIFY(kinds.contains(QStringLiteral("entry")));
        QVERIFY(kinds.contains(QStringLiteral("text")));
        QVERIFY(kinds.contains(QStringLiteral("info")));
    }
};

QTEST_GUILESS_MAIN(TstEntries)
#include "tst_entries.moc"

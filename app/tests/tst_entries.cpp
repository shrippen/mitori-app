#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QTest>

#include "bundleshelf.h"
#include "catalog.h"
#include "programme.h"

// Programme::entry() against the lists and its stand-in (tst_programme.cpp is at its size limit).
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

    // A known technique is itself; an unknown one (a newer catalogue) gets a stand-in that says so.
    void standsInForGone()
    {
        const Programme programme;
        const QString known = QStringLiteral("shinkitoho/odachi/5");
        QCOMPARE(programme.entryOrGone(known), programme.entry(known));
        QCOMPARE(programme.labelOrGone(known), programme.techniqueLabel(known));

        const QString unknown = QStringLiteral("gibt/es/nicht");
        const QString gone = QStringLiteral("Technique no longer in the programme");
        const QVariantMap standIn{{QStringLiteral("id"), unknown},
                                  {QStringLiteral("title"), gone},
                                  {QStringLiteral("disciplineName"), QString()},
                                  {QStringLiteral("gradeName"), QString()}};
        QCOMPARE(programme.entryOrGone(unknown), standIn);
        QCOMPARE(programme.labelOrGone(unknown), gone);
        QCOMPARE(Programme::goneTitle(unknown), gone);
    }

    // A Lernpaket's technique counts as known once installed. Before, the stand-in says that the
    // package is not here; with the package known (also removed), that the technique is gone.
    void standsInForLesson()
    {
        const Programme programme;
        const QString irimi = QStringLiteral("lern/test-lesson/irimi");
        const QString away = QStringLiteral("Package not on this device");
        const QString gone = QStringLiteral("Technique no longer in the programme");
        const QString dropped = QStringLiteral("lern/test-lesson/dropped");
        QCOMPARE(programme.entryOrGone(irimi).value(QStringLiteral("title")).toString(), away);
        QCOMPARE(programme.labelOrGone(irimi), away);

        QFile file(QStringLiteral(TEST_BUNDLE_DIR "/inhalt.json"));
        QVERIFY(file.open(QIODevice::ReadOnly));
        const QJsonObject content = QJsonDocument::fromJson(file.readAll()).object();
        QVERIFY(BundleShelf::shared().installed(QStringLiteral("test-lesson"), 1, {}, {}, {}, content));
        QCOMPARE(programme.entryOrGone(irimi), programme.entry(irimi));
        QCOMPARE(programme.labelOrGone(irimi), programme.techniqueLabel(irimi));
        QCOMPARE(programme.entryOrGone(dropped).value(QStringLiteral("title")).toString(), gone);
        QCOMPARE(programme.labelOrGone(dropped), gone);
        QVERIFY(BundleShelf::shared().remove(QStringLiteral("test-lesson")));
        QCOMPARE(programme.labelOrGone(dropped), gone);
    }

    void cleanupTestCase()
    {
        QDir(BundleShelf::defaultRoot()).removeRecursively();
    }
};

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    // The Lernpakete's shelf in a folder of the tests' own.
    QStandardPaths::setTestModeEnabled(true);
    QCoreApplication::setApplicationName(QStringLiteral("mitori-test-entries"));
    QDir(BundleShelf::defaultRoot()).removeRecursively();
    TstEntries test;
    return QTest::qExec(&test, argc, argv);
}
#include "tst_entries.moc"

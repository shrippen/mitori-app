#include <QSettings>
#include <QSignalSpy>
#include <QSqlDatabase>
#include <QSqlQuery>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QTest>

#include "practice.h"

using namespace Qt::StringLiterals;

// What Practice reports when the log refuses a write, and after the next one that works.
class TstPracticeSave : public QObject
{
    Q_OBJECT

    // One statement on the log through a connection of its own.
    static bool exec(const QString &path, const QString &sql)
    {
        bool ok = false;
        {
            QSqlDatabase db = QSqlDatabase::addDatabase(u"QSQLITE"_s, u"breaker"_s);
            db.setDatabaseName(path);
            ok = db.open() && QSqlQuery(db).exec(sql);
        }
        QSqlDatabase::removeDatabase(u"breaker"_s);
        return ok;
    }

    // The signals in the order they came.
    static void record(Practice &p, QStringList &seen)
    {
        connect(&p, &Practice::changed, &p, [&seen] { seen << u"changed"_s; });
        connect(&p, &Practice::notesChanged, &p, [&seen] { seen << u"notes"_s; });
        connect(&p, &Practice::errorChanged, &p, [&seen, &p] { seen << (p.errorString().isEmpty() ? u"cleared"_s : u"error"_s); });
    }

private slots:
    void initTestCase()
    {
        QStandardPaths::setTestModeEnabled(true);
        QSettings().clear();
    }

    void failedSaveReportedOnce_data()
    {
        QTest::addColumn<QString>("table");
        QTest::addColumn<QString>("error");
        QTest::addColumn<QString>("signal");
        QTest::newRow("rating") << u"ratings"_s << u"The rating could not be saved: "_s << u"changed"_s;
        QTest::newRow("note") << u"notes"_s << u"The note could not be saved: "_s << u"notes"_s;
        QTest::newRow("round") << u"exam_rounds"_s << u"The exam round could not be saved: "_s << u"changed"_s;
    }

    void failedSaveReportedOnce()
    {
        QFETCH(QString, table);
        QFETCH(QString, error);
        QFETCH(QString, signal);
        QTemporaryDir dir;
        const QString path = dir.filePath(u"log.sqlite"_s);
        Practice practice(path);
        const auto save = [&] {
            if (table == u"ratings"_s) {
                return practice.rate(u"a"_s, 3);
            }
            if (table == u"notes"_s) {
                return practice.addNote(u"a"_s, u"Hüfte"_s);
            }
            return practice.saveRound(u"aikido"_s, u"k5"_s, {QVariantMap{{u"id"_s, u"a"_s}, {u"level"_s, 3}}});
        };
        QVERIFY(exec(path, u"CREATE TRIGGER refuse BEFORE INSERT ON %1 BEGIN SELECT RAISE(ABORT, 'refused'); END"_s.arg(table)));

        QStringList seen;
        record(practice, seen);
        QVERIFY(!save());
        QCOMPARE(seen, QStringList{u"error"_s});
        QVERIFY2(practice.errorString().startsWith(error), qPrintable(practice.errorString()));
        QVERIFY2(practice.errorString().contains(u"refused"_s), qPrintable(practice.errorString()));

        QVERIFY(exec(path, u"DROP TRIGGER refuse"_s));
        seen.clear();
        QVERIFY(save());
        QCOMPARE(seen, (QStringList{signal, u"cleared"_s}));
        QCOMPARE(practice.errorString(), QString());

        // Without an error there is nothing to clear.
        seen.clear();
        QVERIFY(save());
        QCOMPARE(seen, QStringList{signal});
    }

    // The unrated round is reported like a failed write and cleared by the next rating.
    void unratedRoundReportedOnce()
    {
        QTemporaryDir dir;
        Practice practice(dir.filePath(u"log.sqlite"_s));
        QStringList seen;
        record(practice, seen);
        QVERIFY(!practice.saveRound(u"aikido"_s, u"k5"_s, {QVariantMap{{u"id"_s, u"a"_s}}}));
        QCOMPARE(seen, QStringList{u"error"_s});

        seen.clear();
        QVERIFY(practice.rate(u"a"_s, 2));
        QCOMPARE(seen, (QStringList{u"changed"_s, u"cleared"_s}));
    }
};

QTEST_GUILESS_MAIN(TstPracticeSave)
#include "tst_practicesave.moc"

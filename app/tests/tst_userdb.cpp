#include <QSqlDatabase>
#include <QSqlQuery>
#include <QTemporaryDir>
#include <QTest>

#include "userdb.h"

class TstUserDb : public QObject
{
    Q_OBJECT

private slots:
    // A step that fails halfway leaves the file as it was, and the next start tries it again.
    void failedStepChangesNothing()
    {
        QTemporaryDir dir;
        const QString path = dir.filePath(QStringLiteral("some.sqlite"));
        const UserDb::Step first = [](QSqlQuery &q) { return q.exec(QStringLiteral("CREATE TABLE a (x)")); };
        const UserDb::Step broken = [](QSqlQuery &q) {
            return UserDb::run(q, {QStringLiteral("CREATE TABLE b (x)"), QStringLiteral("NO SQL")});
        };
        const UserDb::Step whole = [](QSqlQuery &q) { return q.exec(QStringLiteral("CREATE TABLE b (x)")); };
        {
            UserDb db(QStringLiteral("some"));
            QCOMPARE(db.open(path, {first, broken}), UserDb::Opened::Failed);
            QVERIFY(!db.errorString().isEmpty());
            QCOMPARE(db.version(), 1);
        }
        UserDb again(QStringLiteral("some"));
        QVERIFY2(again.open(path, {first, whole}) == UserDb::Opened::Ready, qPrintable(again.errorString()));
        QCOMPARE(again.version(), 2);
    }

    // A damaged file may name a version below 0: it starts over, like one without a version.
    void versionBelowZeroStartsOver()
    {
        QTemporaryDir dir;
        const QString path = dir.filePath(QStringLiteral("some.sqlite"));
        {
            QSqlDatabase raw = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), QStringLiteral("raw"));
            raw.setDatabaseName(path);
            QVERIFY(raw.open());
            QVERIFY(QSqlQuery(raw).exec(QStringLiteral("PRAGMA user_version = -1")));
        }
        QSqlDatabase::removeDatabase(QStringLiteral("raw"));

        UserDb db(QStringLiteral("some"));
        const UserDb::Step first = [](QSqlQuery &q) { return q.exec(QStringLiteral("CREATE TABLE a (x)")); };
        QVERIFY2(db.open(path, {first}) == UserDb::Opened::Ready, qPrintable(db.errorString()));
        QCOMPARE(db.version(), 1);
    }
};

QTEST_MAIN(TstUserDb)
#include "tst_userdb.moc"

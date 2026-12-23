#include <QSettings>
#include <QSignalSpy>
#include <QStandardPaths>
#include <QTest>

#include "backup.h"
#include "coursebook.h"
#include "courses.h"
#include "practice.h"
#include "syncbench.h"

// What follows new data (Sync::connectData): a backup merged or put in place, and what a sync
// brought.
class TstRestore : public SyncBench
{
    Q_OBJECT

    static inline const QString kRated = u"aikido/k5/a"_s;

    // A device as the app holds it: the services, joined as Sync::create does.
    struct App {
        Sync sync;
        Backup backup;
        Practice practice;
        Courses courses;

        explicit App(const Device &d)
            : sync(d.practice, d.courses, d.media, d.folder, d.store)
            , backup(d.practice, d.courses, d.media, work(d))
            , practice(d.practice)
            , courses(d.courses, QUrl(), d.folder + u"-kalender.ics"_s, Catalog::bundled())
        {
            sync.connectData(&backup, &practice, &courses);
        }

        // With an account and the sync on.
        void turnOn(const QString &server)
        {
            sync.setAccount(server, u"ich"_s, u"geheim"_s, u"Telefon"_s);
            sync.setEnabled(true);
        }
    };

    static QString work(const Device &d) { return d.folder + u"-backup"_s; }

    static void rate(const Device &d)
    {
        PracticeLog log;
        QVERIFY(log.open(d.practice));
        QVERIFY(!log.add(kRated, 3, now(), u"quelle"_s).uid.isEmpty());
    }

    // A backup of a device with a rating of 3 and a notebook.
    QUrl backupFile(const QString &name) const
    {
        const Device d = device(name);
        rate(d);
        CourseBook book;
        book.open(d.courses);
        CourseBook::Course c;
        c.title = u"Sicherungs-Kurs"_s;
        c.first = c.last = QDate(2026, 7, 4);
        book.addCourse(c, now(), u"quelle"_s);

        Backup backup(d.practice, d.courses, d.media, work(d));
        const QUrl zip = QUrl::fromLocalFile(m_dir.filePath(name + u".zip"_s));
        return backup.save(zip) ? zip : QUrl();
    }

private slots:
    void initTestCase()
    {
        QStandardPaths::setTestModeEnabled(true);
        QSettings().clear();
        QVERIFY(m_dir.isValid());
    }

    // Replacing through the backup is enough: the sync goes off, without anyone telling it.
    void replaceTurnsSyncOff()
    {
        const QUrl zip = backupFile(u"quelle-ersetzen"_s);
        App app(device(u"app-ersetzen"_s));
        app.turnOn(u"https://example.org/dav/"_s);
        QVERIFY(!app.backup.inspect(zip).isEmpty());

        QSignalSpy replaced(&app.backup, &Backup::replaced);
        QSignalSpy courses(&app.courses, &Courses::changed);
        QVERIFY2(app.backup.replace(), qPrintable(app.backup.errorString()));
        QCOMPARE(replaced.count(), 1);
        QVERIFY(!app.sync.enabled());
        QVERIFY(app.sync.afterReplace());

        // The services show the new data.
        QCOMPARE(app.practice.level(kRated), 3);
        QCOMPARE(courses.count(), 1);
        QCOMPARE(app.courses.notebooks().size(), 1);
    }

    // Merging keeps the sync on; the services read anew.
    void mergeKeepsSyncOn()
    {
        const QUrl zip = backupFile(u"quelle-mischen"_s);
        App app(device(u"app-mischen"_s));
        app.turnOn(u"https://example.org/dav/"_s);
        QVERIFY(!app.backup.inspect(zip).isEmpty());

        QSignalSpy replaced(&app.backup, &Backup::replaced);
        QSignalSpy courses(&app.courses, &Courses::changed);
        const int notes = app.practice.notesRevision();
        QVERIFY2(app.backup.restore(), qPrintable(app.backup.errorString()));
        QCOMPARE(app.practice.notesRevision(), notes + 1);
        QCOMPARE(replaced.count(), 0);
        QVERIFY(app.sync.enabled());
        QVERIFY(!app.sync.afterReplace());
        QCOMPARE(app.practice.level(kRated), 3);
        QCOMPARE(courses.count(), 1);
    }

    // A replace that fails changes nothing, the sync stays on.
    void failedReplaceKeepsSync()
    {
        const QUrl zip = backupFile(u"quelle-kaputt"_s);
        const Device d = device(u"app-kaputt"_s);
        App app(d);
        app.turnOn(u"https://example.org/dav/"_s);
        QVERIFY(!app.backup.inspect(zip).isEmpty());

        QFile inspected(work(d) + u"/eingelesen.zip"_s);
        QVERIFY(inspected.open(QIODevice::WriteOnly | QIODevice::Truncate));
        inspected.write("kein zip");
        inspected.close();

        QSignalSpy replaced(&app.backup, &Backup::replaced);
        QSignalSpy courses(&app.courses, &Courses::changed);
        QVERIFY(!app.backup.replace());
        QCOMPARE(replaced.count(), 0);
        QVERIFY(app.sync.enabled());
        QVERIFY(!app.sync.afterReplace());
        QCOMPARE(courses.count(), 0);
    }

    // A second Mitori that ends leaves what the first has read; the first takes its own along.
    void otherEndingKeepsInspected()
    {
        const QUrl zip = backupFile(u"quelle-zweite"_s);
        const Device d = device(u"app-zweite"_s);
        const QString inspected = work(d) + u"/eingelesen.zip"_s;
        {
            Backup first(d.practice, d.courses, d.media, work(d));
            QVERIFY(!first.inspect(zip).isEmpty());
            {
                Backup second(d.practice, d.courses, d.media, work(d));
            }
            QVERIFY2(first.restore(), qPrintable(first.errorString()));

            QVERIFY(!first.inspect(zip).isEmpty());
        }
        QVERIFY(!QFile::exists(inspected));
    }

    // What a sync brought, the services read anew.
    void mergedReloadsServices()
    {
        FakeDav dav;
        const Device a = device(u"neu-telefon"_s);
        Sync phone(a.practice, a.courses, a.media, a.folder, a.store);
        phone.setAccount(dav.url(), u"ich"_s, u"geheim"_s, u"Telefon"_s);
        phone.setEnabled(true);
        rate(a);
        QVERIFY2(synced(phone), qPrintable(phone.errorString()));

        App tablet(device(u"neu-tablet"_s));
        tablet.turnOn(dav.url());
        QSignalSpy courses(&tablet.courses, &Courses::changed);
        QCOMPARE(tablet.practice.level(kRated), 0);
        const int notes = tablet.practice.notesRevision();
        QVERIFY2(synced(tablet.sync), qPrintable(tablet.sync.errorString()));
        QCOMPARE(tablet.practice.notesRevision(), notes + 1);
        QCOMPARE(tablet.practice.level(kRated), 3);
        QCOMPARE(courses.count(), 1);
    }
};

QTEST_GUILESS_MAIN(TstRestore)
#include "tst_restore.moc"

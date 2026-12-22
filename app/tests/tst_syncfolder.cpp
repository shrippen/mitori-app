#include <QBuffer>
#include <QSettings>
#include <QStandardPaths>
#include <QTest>

#include "mediastore.h"
#include "sync.h"
#include "syncbench.h"
#include "syncjob.h"
#include "zipwriter.h"

// What lies in the sync's folder: an archive this device cannot read, media nobody names any
// more, an address without encryption.
class TstSyncFolder : public SyncBench
{
    Q_OBJECT

    static void addNote(const Device &d, const QString &text, const QString &media = {})
    {
        PracticeLog log;
        QVERIFY(log.open(d.practice));
        QVERIFY(!log.addNote(u"aikido/k5/a"_s, text, now(), u"x"_s, media).uid.isEmpty());
    }

    static void join(Sync &sync, const FakeDav &dav, const QString &name)
    {
        sync.setAccount(dav.url(), u"ich"_s, u"geheim"_s, name);
        sync.setEnabled(true);
    }

    static QString archiveOf(const QString &id) { return u"/dav/Mitori/geraete/"_s + id + u".zip"_s; }

    // The open conflicts of a device without `theirId`, as 0.4.1 wrote them.
    static void forgetIds(const QString &folder)
    {
        SyncAccount account(folder, std::make_shared<FakeSecretStore>());
        QList<TableMerge::Conflict> conflicts = account.conflicts();
        QVERIFY(!conflicts.isEmpty());
        for (TableMerge::Conflict &c : conflicts) {
            c.theirId.clear();
        }
        QVERIFY(account.setConflicts(conflicts));
    }

private slots:
    void initTestCase()
    {
        QStandardPaths::setTestModeEnabled(true);
        QSettings().clear();
        QVERIFY(m_dir.isValid());
    }

    // One device's archive is damaged (an upload cut off): what the third sent still comes in, the
    // damaged one is named. This device's data waits until all can be read; with the archive
    // deleted it goes up.
    void damagedArchive()
    {
        FakeDav dav;
        const Device a = device(u"heil-a"_s);
        const Device b = device(u"heil-b"_s);
        const Device c = device(u"heil-c"_s);
        Sync phone(a.practice, a.courses, a.media, a.folder, a.store);
        Sync one(b.practice, b.courses, b.media, b.folder, b.store);
        Sync two(c.practice, c.courses, c.media, c.folder, c.store);
        join(phone, dav, u"Telefon"_s);
        join(one, dav, u"Tablet"_s);
        join(two, dav, u"Rechner"_s);
        QVERIFY(synced(one));
        const QString oneFile = dav.files.firstKey();
        QVERIFY(synced(two));
        // The archive read first is the damaged one: the other comes in after it.
        const QString brokenFile = dav.files.firstKey();
        QVERIFY(synced(phone));

        const bool oneBroken = brokenFile == oneFile;
        Sync &broken = oneBroken ? one : two;
        Sync &whole = oneBroken ? two : one;
        const QString id = brokenFile.section(u'/', -1).chopped(4);
        addNote(oneBroken ? c : b, u"vom heilen"_s);
        QVERIFY(synced(whole));

        dav.files[brokenFile] = dav.files.value(brokenFile).left(100);
        const auto before = dav.files;
        addNote(a, u"vom Telefon"_s);
        QVERIFY(!synced(phone));
        QCOMPARE(texts(a.practice), (QStringList{u"vom Telefon"_s, u"vom heilen"_s}));
        QCOMPARE(dav.files, before);
        int damaged = 0;
        for (const QVariant &d : phone.devices()) {
            const QVariantMap m = d.toMap();
            if (m.value(u"archive"_s).value<Sync::Archive>() == Sync::Archive::Fine) {
                continue;
            }
            ++damaged;
            QCOMPARE(m.value(u"archive"_s).value<Sync::Archive>(), Sync::Archive::Damaged);
            QCOMPARE(m.value(u"id"_s).toString(), id);
            QCOMPARE(m.value(u"name"_s).toString(), oneBroken ? u"Tablet"_s : u"Rechner"_s);
        }
        QCOMPARE(damaged, 1);
        QCOMPARE(phone.devices().size(), 2);

        phone.forgetDevice(id);
        QVERIFY(QTest::qWaitFor([&] { return !phone.busy(); }, 20000));
        QVERIFY2(phone.errorString().isEmpty(), qPrintable(phone.errorString()));
        QVERIFY(!dav.files.contains(brokenFile));

        // The device comes back by itself, with everybody's notes.
        QVERIFY(synced(broken));
        QVERIFY(dav.files.contains(brokenFile));
        QCOMPARE(texts(oneBroken ? b.practice : c.practice), (QStringList{u"vom Telefon"_s, u"vom heilen"_s}));
    }

    // While another device's archive cannot be read, a note changed on both sides is not sent: read
    // again, it is a conflict, and no text is lost.
    void damagedKeepsConflict()
    {
        FakeDav dav;
        const Device a = device(u"streit-a"_s);
        const Device b = device(u"streit-b"_s);
        Sync phone(a.practice, a.courses, a.media, a.folder, a.store);
        Sync tablet(b.practice, b.courses, b.media, b.folder, b.store);
        join(phone, dav, u"Telefon"_s);
        join(tablet, dav, u"Tablet"_s);
        addNote(a, u"Anfang"_s);
        QVERIFY(synced(phone));
        QVERIFY(synced(tablet));
        QVERIFY(synced(phone));
        QString uid;
        {
            PracticeLog log;
            QVERIFY(log.open(a.practice));
            uid = log.allNotes().constFirst().uid;
        }

        change(b.practice, uid, u"Tablet-Text"_s);
        QVERIFY(synced(tablet));
        const auto files = dav.files;
        for (auto it = dav.files.begin(); it != dav.files.end(); ++it) {
            it.value() = it.value().left(100);
        }
        change(a.practice, uid, u"Telefon-Text"_s);
        QVERIFY(!synced(phone));

        dav.files = files;
        QVERIFY(synced(phone));
        QCOMPARE(phone.conflicts().size(), 1);
        QCOMPARE(phone.conflicts().constFirst().toMap().value(u"theirs"_s).toString(), u"Tablet-Text"_s);

        // The open conflict stays while the archive is damaged once more.
        for (auto it = dav.files.begin(); it != dav.files.end(); ++it) {
            it.value() = it.value().left(100);
        }
        QVERIFY(!synced(phone));
        QCOMPARE(phone.conflicts().size(), 1);
        QCOMPARE(texts(a.practice), QStringList{u"Telefon-Text"_s});
    }

    // Deleting a damaged archive loses no text either: its device finds its data gone from the
    // folder, so what it had sent may never have been seen, and an open conflict stays open.
    void deletedKeepsTexts_data()
    {
        QTest::addColumn<bool>("open");
        QTest::addColumn<bool>("old");      // written by 0.4.1, which named no device id
        QTest::newRow("conflict not seen yet") << false << false;
        QTest::newRow("conflict open") << true << false;
        QTest::newRow("conflict open, of 0.4.1") << true << true;
    }
    void deletedKeepsTexts()
    {
        QFETCH(bool, open);
        QFETCH(bool, old);
        FakeDav dav;
        const QString tag = QString::number(open) + QString::number(old);
        const Device a = device(u"weg-a"_s + tag);
        const Device b = device(u"weg-b"_s + tag);
        Sync phone(a.practice, a.courses, a.media, a.folder, a.store);
        Sync tablet(b.practice, b.courses, b.media, b.folder, b.store);
        join(phone, dav, u"Telefon"_s);
        join(tablet, dav, u"Tablet"_s);
        addNote(a, u"Anfang"_s);
        QVERIFY(synced(phone));
        const QString phoneFile = dav.files.firstKey();
        QVERIFY(synced(tablet));
        QVERIFY(synced(phone));
        QString uid;
        {
            PracticeLog log;
            QVERIFY(log.open(a.practice));
            uid = log.allNotes().constFirst().uid;
        }

        change(b.practice, uid, u"Tablet-Text"_s);
        QVERIFY(synced(tablet));
        change(a.practice, uid, u"Telefon-Text"_s);
        if (open) {
            QVERIFY(synced(phone));
            QCOMPARE(phone.conflicts().size(), 1);
        }
        if (old) {
            forgetIds(a.folder);
        }
        QString tabletFile;
        for (auto it = dav.files.begin(); it != dav.files.end(); ++it) {
            if (it.key() != phoneFile) {
                it.value() = it.value().left(100);
                tabletFile = it.key();
            }
        }
        QVERIFY(!synced(phone));
        phone.forgetDevice(tabletFile.section(u'/', -1).chopped(4));
        QVERIFY(QTest::qWaitFor([&] { return !phone.busy(); }, 20000));
        QVERIFY(!dav.files.contains(tabletFile));
        QVERIFY(synced(phone));
        QCOMPARE(phone.conflicts().size(), open ? 1 : 0);

        QVERIFY(synced(tablet));
        QCOMPARE(texts(b.practice), QStringList{u"Tablet-Text"_s});
        QCOMPARE(tablet.conflicts().size(), 1);
        QCOMPARE(tablet.conflicts().constFirst().toMap().value(u"theirs"_s).toString(), u"Telefon-Text"_s);
    }

    // Two devices of one name (a phone is called as its system): the conflict with the deleted one
    // stays, though the other was read.
    void sameNameKeepsConflict()
    {
        FakeDav dav;
        const Device a = device(u"name-a"_s);
        const Device b = device(u"name-b"_s);
        const Device c = device(u"name-c"_s);
        Sync desk(a.practice, a.courses, a.media, a.folder, a.store);
        Sync tablet(b.practice, b.courses, b.media, b.folder, b.store);
        Sync phone(c.practice, c.courses, c.media, c.folder, c.store);
        join(desk, dav, u"Rechner"_s);
        join(tablet, dav, u"Android 16"_s);
        join(phone, dav, u"Android 16"_s);
        addNote(a, u"Anfang"_s);
        QVERIFY(synced(desk));
        QVERIFY(synced(tablet));
        const QStringList others = dav.files.keys();
        QVERIFY(synced(phone));
        QVERIFY(synced(desk));
        QString uid;
        {
            PracticeLog log;
            QVERIFY(log.open(a.practice));
            uid = log.allNotes().constFirst().uid;
        }
        change(c.practice, uid, u"Telefon-Text"_s);
        QVERIFY(synced(phone));
        change(a.practice, uid, u"Rechner-Text"_s);
        QVERIFY(synced(desk));
        QCOMPARE(desk.conflicts().size(), 1);

        QString phoneFile;
        for (const QString &file : dav.files.keys()) {
            phoneFile = others.contains(file) ? phoneFile : file;
        }
        dav.files[phoneFile] = dav.files.value(phoneFile).left(100);
        desk.forgetDevice(phoneFile.section(u'/', -1).chopped(4));
        QVERIFY(QTest::qWaitFor([&] { return !desk.busy(); }, 20000));
        QVERIFY(!dav.files.contains(phoneFile));
        QVERIFY(synced(desk));
        QCOMPARE(desk.conflicts().size(), 1);
        QCOMPARE(desk.conflicts().constFirst().toMap().value(u"theirs"_s).toString(), u"Telefon-Text"_s);
    }

    // Its archive deleted, and another one unreadable: this device does not send for a while. A
    // conflict solved stays solved, and a change made there only comes in without one.
    void waitingSolvesOnce()
    {
        FakeDav dav;
        const Device a = device(u"warten-a"_s);
        const Device b = device(u"warten-b"_s);
        Sync phone(a.practice, a.courses, a.media, a.folder, a.store);
        Sync tablet(b.practice, b.courses, b.media, b.folder, b.store);
        join(phone, dav, u"Telefon"_s);
        join(tablet, dav, u"Tablet"_s);
        addNote(a, u"Anfang"_s);
        QVERIFY(synced(phone));
        const QString phoneFile = dav.files.firstKey();
        QVERIFY(synced(tablet));
        QVERIFY(synced(phone));
        QString uid;
        {
            PracticeLog log;
            QVERIFY(log.open(a.practice));
            uid = log.allNotes().constFirst().uid;
        }
        change(b.practice, uid, u"Tablet-Text"_s);
        QVERIFY(synced(tablet));
        change(a.practice, uid, u"Telefon-Text"_s);
        dav.files.remove(phoneFile);
        dav.files.insert(archiveOf(u"kaputt"_s), "x");
        QVERIFY(!synced(phone));
        QCOMPARE(phone.conflicts().size(), 1);
        QVERIFY(phone.resolve(0, Sync::Choice::Mine));
        QVERIFY(!synced(phone));
        QCOMPARE(phone.conflicts().size(), 0);
        QVERIFY(!synced(phone));
        QCOMPARE(phone.conflicts().size(), 0);
        QCOMPARE(texts(a.practice), QStringList{u"Telefon-Text"_s});

        dav.files.remove(archiveOf(u"kaputt"_s));
        QVERIFY(synced(phone));
        QVERIFY(synced(tablet));
        QCOMPARE(texts(b.practice), QStringList{u"Telefon-Text"_s});
    }

    // Once not sent (another archive was unreadable), then its own archive deleted unread: its
    // text is still not replaced without a word.
    void deletedAfterWaiting()
    {
        FakeDav dav;
        const Device a = device(u"spaet-a"_s);
        const Device b = device(u"spaet-b"_s);
        Sync phone(a.practice, a.courses, a.media, a.folder, a.store);
        Sync tablet(b.practice, b.courses, b.media, b.folder, b.store);
        join(phone, dav, u"Telefon"_s);
        join(tablet, dav, u"Tablet"_s);
        addNote(a, u"Anfang"_s);
        QVERIFY(synced(phone));
        const QString phoneFile = dav.files.firstKey();
        QVERIFY(synced(tablet));
        QString uid;
        {
            PracticeLog log;
            QVERIFY(log.open(a.practice));
            uid = log.allNotes().constFirst().uid;
        }
        change(b.practice, uid, u"Tablet-Text"_s);
        QVERIFY(synced(tablet));
        dav.files.insert(archiveOf(u"kaputt"_s), "x");
        QVERIFY(!synced(tablet));

        for (const QString &file : dav.files.keys()) {
            if (file != phoneFile) {
                dav.files.remove(file);
            }
        }
        change(a.practice, uid, u"Telefon-Text"_s);
        QVERIFY(synced(phone));
        QVERIFY(synced(tablet));
        QCOMPARE(texts(b.practice), QStringList{u"Tablet-Text"_s});
        QCOMPARE(tablet.conflicts().size(), 1);
    }

    // Repaired in the meantime, an archive is not deleted.
    void repairedStays()
    {
        FakeDav dav;
        const Device a = device(u"repariert-a"_s);
        const Device b = device(u"repariert-b"_s);
        Sync phone(a.practice, a.courses, a.media, a.folder, a.store);
        Sync tablet(b.practice, b.courses, b.media, b.folder, b.store);
        join(phone, dav, u"Telefon"_s);
        join(tablet, dav, u"Tablet"_s);
        QVERIFY(synced(tablet));
        const QString file = dav.files.firstKey();
        phone.forgetDevice(file.section(u'/', -1).chopped(4));
        QVERIFY(QTest::qWaitFor([&] { return !phone.busy(); }, 20000));
        QVERIFY(dav.files.contains(file));
        QCOMPARE(phone.devices().size(), 1);
    }

    // This device's own data broken: that is the failure, not the other's archive.
    void ownDataBroken()
    {
        FakeDav dav;
        const Device a = device(u"kaputt-a"_s);
        const Device b = device(u"kaputt-b"_s);
        Sync phone(a.practice, a.courses, a.media, a.folder, a.store);
        Sync tablet(b.practice, b.courses, b.media, b.folder, b.store);
        join(phone, dav, u"Telefon"_s);
        join(tablet, dav, u"Tablet"_s);
        QVERIFY(synced(tablet));
        QVERIFY(synced(phone));

        for (const QString &suffix : {QString(), u"-wal"_s, u"-shm"_s}) {
            QFile::remove(a.courses + suffix);
        }
        QFile broken(a.courses);
        QVERIFY(broken.open(QIODevice::WriteOnly));
        broken.write(QByteArray(8192, 'x'));
        broken.close();
        QVERIFY(!synced(phone));
        QVERIFY2(phone.errorString().startsWith(u"The sync failed"_s), qPrintable(phone.errorString()));
        QCOMPARE(phone.devices().constFirst().toMap().value(u"archive"_s).value<Sync::Archive>(), Sync::Archive::Fine);
    }

    // An archive of a newer Mitori says so: updating helps, deleting would not.
    void newerArchive()
    {
        FakeDav dav;
        const Device a = device(u"neu-a"_s);
        Sync phone(a.practice, a.courses, a.media, a.folder, a.store);
        join(phone, dav, u"Telefon"_s);
        QVERIFY(synced(phone));

        QBuffer buffer;
        buffer.open(QIODevice::WriteOnly);
        ZipWriter zip(&buffer);
        QVERIFY(zip.add(u"manifest.json"_s, R"({"app": "Mitori", "format": 99, "version": "99.0.0", "name": "Tablet"})"));
        QVERIFY(zip.finish());
        dav.files.insert(archiveOf(u"neuer"_s), buffer.data());
        QVERIFY(!synced(phone));
        const QVariantMap d = phone.devices().constFirst().toMap();
        QCOMPARE(d.value(u"archive"_s).value<Sync::Archive>(), Sync::Archive::Newer);
        QCOMPARE(d.value(u"name"_s).toString(), u"Tablet"_s);
    }

    // A deleted note's photo goes from the folder too, once it is old; one still named stays, and so
    // does a young one (its note may still be on its way) and a file that is not Mitori's.
    void unnamedMediaGoes()
    {
        FakeDav dav;
        const Device a = device(u"medien-a"_s);
        Sync phone(a.practice, a.courses, a.media, a.folder, a.store);
        join(phone, dav, u"Telefon"_s);
        QVERIFY(MediaStore(a.media).adopt(u"named.jpg"_s, "jpeg"));
        addNote(a, u"mit Foto"_s, u"named.jpg"_s);
        QVERIFY(synced(phone));

        const QString folder = u"/dav/Mitori/medien/"_s;
        const QDateTime old = QDateTime::currentDateTimeUtc().addDays(-SyncJob::kMediaGraceDays - 1);
        for (const QString &name : {u"old.jpg"_s, u"young.jpg"_s, u"old.txt"_s}) {
            dav.files.insert(folder + name, "x");
        }
        for (const QString &name : {u"old.jpg"_s, u"old.txt"_s, u"named.jpg"_s}) {
            dav.modified.insert(folder + name, old);
        }
        // Named, though the file is not on this device: it stays.
        QVERIFY(MediaStore(a.media).remove(u"named.jpg"_s));
        QVERIFY(synced(phone));
        QVERIFY(!dav.files.contains(folder + u"old.jpg"_s));
        QVERIFY(dav.files.contains(folder + u"young.jpg"_s));
        QVERIFY(dav.files.contains(folder + u"old.txt"_s));
        QVERIFY(dav.files.contains(folder + u"named.jpg"_s));
    }

    // The age counts by the server's clock: a device whose clock runs ahead deletes nothing young.
    void ageByServerClock()
    {
        FakeDav dav;
        dav.clock = QDateTime::currentDateTimeUtc().addDays(-SyncJob::kMediaGraceDays - 10);
        const Device a = device(u"uhr-a"_s);
        Sync phone(a.practice, a.courses, a.media, a.folder, a.store);
        join(phone, dav, u"Telefon"_s);
        const QString file = u"/dav/Mitori/medien/new.jpg"_s;
        dav.files.insert(file, "x");
        dav.modified.insert(file, dav.clock.addDays(-1));
        QVERIFY(synced(phone));
        QVERIFY(dav.files.contains(file));
    }

    void openConnection_data()
    {
        QTest::addColumn<QString>("server");
        QTest::addColumn<QString>("saved");
        QTest::addColumn<bool>("open");
        QTest::newRow("https") << u"https://cloud.example.org/x/"_s << u"https://cloud.example.org/x/"_s << false;
        QTest::newRow("http") << u"http://cloud.example.org/x"_s << u"http://cloud.example.org/x/"_s << true;
        QTest::newRow("http at home") << u"http://192.168.0.2/x/"_s << u"http://192.168.0.2/x/"_s << true;
        QTest::newRow("this computer") << u"http://localhost:8080/x/"_s << u"http://localhost:8080/x/"_s << false;
        QTest::newRow("no scheme") << u"cloud.example.org/x"_s << u"https://cloud.example.org/x/"_s << false;
        QTest::newRow("none") << QString() << QString() << false;
    }
    void openConnection()
    {
        QFETCH(QString, server);
        const Device d = device(u"offen-"_s + QString::fromLatin1(QTest::currentDataTag()));
        Sync sync(d.practice, d.courses, d.media, d.folder, d.store);
        sync.setAccount(server, u"ich"_s, u"geheim"_s, u"X"_s);
        QTEST(sync.server(), "saved");
        QTEST(sync.openConnection(), "open");
    }
};

QTEST_GUILESS_MAIN(TstSyncFolder)
#include "tst_syncfolder.moc"

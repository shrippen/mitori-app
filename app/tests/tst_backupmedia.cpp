#include <QDir>
#include <QFile>
#include <QSignalSpy>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QTest>

#include "backup.h"
#include "mediastore.h"
#include "practicelog.h"

using namespace Qt::StringLiterals;

// The backup's photos and voice notes when a merge cannot take one of them.
class TstBackupMedia : public QObject
{
    Q_OBJECT

    QTemporaryDir m_dir;

    enum class Failure { Damaged, Unwritable };

    static constexpr QByteArrayView kSecondBytes = "zweite-datei";

private slots:
    void initTestCase()
    {
        QStandardPaths::setTestModeEnabled(true);
        QVERIFY(m_dir.isValid());
    }

    void mergeFails_data()
    {
        QTest::addColumn<int>("failure");
        QTest::addColumn<QString>("message");
        QTest::addColumn<QStringList>("kept");
        QTest::newRow("damaged") << int(Failure::Damaged)
                                 << u"The backup could not be restored: the archive is damaged"_s
                                 << QStringList{u"a.jpg"_s};
        QTest::newRow("unwritable") << int(Failure::Unwritable)
                                    << u"The backup could not be restored: a.jpg could not be saved"_s
                                    << QStringList();
    }

    // The rows come first, so they stay, as do the files taken before the failing one.
    void mergeFails()
    {
        QFETCH(int, failure);
        QFETCH(QString, message);
        QFETCH(QStringList, kept);
        const QString from = m_dir.filePath(QString::fromLatin1(QTest::currentDataTag()) + u"-from"_s);
        const QString to = m_dir.filePath(QString::fromLatin1(QTest::currentDataTag()) + u"-to"_s);
        QVERIFY(QDir().mkpath(from));
        QVERIFY(QDir().mkpath(to));

        const QDateTime at(QDate(2026, 11, 1), QTime(9, 0), QTimeZone::UTC);
        MediaStore media(from + u"/medien"_s);
        QVERIFY(media.adopt(u"a.jpg"_s, "erste-datei"));
        QVERIFY(media.adopt(u"b.m4a"_s, kSecondBytes.toByteArray()));
        {
            PracticeLog log;
            QVERIFY(log.open(from + u"/mitori.sqlite"_s));
            log.addNote(u"aikido/k5/a"_s, {}, at, u"d"_s, u"a.jpg"_s);
            log.addNote(u"aikido/k5/b"_s, {}, at, u"d"_s, u"b.m4a"_s);
        }
        const QString zip = from + u"/sicherung.zip"_s;
        Backup source(from + u"/mitori.sqlite"_s, from + u"/lehrgaenge.sqlite"_s, media.root(), from + u"/work"_s);
        QVERIFY(source.save(QUrl::fromLocalFile(zip)));

        if (failure == int(Failure::Damaged)) {
            // Stored, not compressed: one changed byte fails the file's CRC, only when read.
            QFile f(zip);
            QVERIFY(f.open(QIODevice::ReadWrite));
            QByteArray raw = f.readAll();
            const qsizetype pos = raw.indexOf(kSecondBytes);
            QVERIFY(pos >= 0);
            raw[pos] = 'X';
            f.seek(0);
            f.write(raw);
        } else {
            // A file stands where the media folder belongs.
            QFile f(to + u"/medien"_s);
            QVERIFY(f.open(QIODevice::WriteOnly));
        }

        Backup backup(to + u"/mitori.sqlite"_s, to + u"/lehrgaenge.sqlite"_s, to + u"/medien"_s, to + u"/work"_s);
        const QVariantMap summary = backup.inspect(QUrl::fromLocalFile(zip));
        QCOMPARE(summary.value(u"media"_s).toInt(), 2);
        QVERIFY(MediaStore(to + u"/medien"_s).names().isEmpty());     // the preview only counts

        QSignalSpy restored(&backup, &Backup::restored);
        QVERIFY(!backup.restore());
        QCOMPARE(backup.errorString(), message);
        QCOMPARE(restored.count(), 0);
        QCOMPARE(MediaStore(to + u"/medien"_s).names(), kept);

        PracticeLog log;
        QVERIFY(log.open(to + u"/mitori.sqlite"_s));
        QCOMPARE(log.notes(u"aikido/k5/b"_s).size(), 1);
    }
};

QTEST_GUILESS_MAIN(TstBackupMedia)
#include "tst_backupmedia.moc"

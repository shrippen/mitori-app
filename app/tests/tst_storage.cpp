#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>
#include <QUrl>

#include "bundleload.h"
#include "bundleshelf.h"
#include "storage.h"
#include "videomove.h"

using namespace Qt::StringLiterals;

// Where the videos lie: VideoMove takes the bundles' folders to another place, Storage runs it for
// the page. Codes and keys stay in the app's data.
class TstStorage : public QObject
{
    Q_OBJECT

    QTemporaryDir m_dir;
    const QString m_id = u"aikido-kyu"_s;
    const QByteArray m_video = QByteArray(9 * 1024 * 1024, 'v');    // more than two pieces

    // A shelf with one loaded bundle: one video file in its folder.
    QString shelfWithBundle(const QString &name)
    {
        const QString root = m_dir.filePath(name);
        BundleShelf shelf(root);
        shelf.unlock(m_id, u"CODE"_s, "key");
        QDir().mkpath(shelf.folder(m_id));
        QFile f(QDir(shelf.folder(m_id)).filePath(u"k5.mkv"_s));
        if (!f.open(QIODevice::WriteOnly)) {
            return {};
        }
        f.write(m_video);
        f.close();
        shelf.installed(m_id, 1, {{u"aikido/k5"_s, u"k5.mkv"_s}}, {}, {});
        return root;
    }

    static QByteArray contents(const QString &path)
    {
        QFile f(path);
        return f.open(QIODevice::ReadOnly) ? f.readAll() : QByteArray();
    }

    // The test bundle's manifest entry (tests/data/bundle), its video from there.
    static QJsonObject newVersion()
    {
        const QByteArray manifest = contents(QStringLiteral(TEST_BUNDLE_DIR "/manifest.json"));
        QJsonObject entry = QJsonDocument::fromJson(manifest).object().value(u"bundles"_s).toArray().first().toObject();
        QJsonArray videos = entry.value(u"videos"_s).toArray();
        QJsonObject video = videos.first().toObject();
        video.insert(u"url"_s, QUrl::fromLocalFile(QStringLiteral(TEST_BUNDLE_DIR "/test.mvb")).toString());
        videos[0] = video;
        entry.insert(u"videos"_s, videos);
        return entry;
    }

private slots:
    void initTestCase()
    {
        QVERIFY(m_dir.isValid());
    }

    // A copy takes every file along and only then removes the old folder.
    void copyMoves()
    {
        const QString root = shelfWithBundle(u"copy"_s);
        const QString to = m_dir.filePath(u"copy-card"_s);
        VideoMove move(root, to, {m_id}, VideoMove::Way::Copy);
        QCOMPARE(move.total(), qint64(m_video.size()));

        QList<qint64> seen;
        const std::atomic_bool cancel = false;
        QCOMPARE(move.run([&seen](qint64 done) { seen << done; }, cancel), VideoMove::Result::Done);
        QCOMPARE(contents(to + u"/aikido-kyu/k5.mkv"_s), m_video);
        QVERIFY(!QFileInfo::exists(root + u"/aikido-kyu"_s));
        QVERIFY(seen.size() >= 3);
        QCOMPARE(seen.last(), qint64(m_video.size()));
        // shelf.json stays where it was.
        QVERIFY(QFileInfo::exists(root + u"/shelf.json"_s));
    }

    // A cancel leaves the old place whole and nothing at the new one.
    void cancelKeepsOld()
    {
        const QString root = shelfWithBundle(u"cancel"_s);
        const QString to = m_dir.filePath(u"cancel-card"_s);
        VideoMove move(root, to, {m_id}, VideoMove::Way::Copy);
        std::atomic_bool cancel = false;
        QCOMPARE(move.run([&cancel](qint64) { cancel = true; }, cancel), VideoMove::Result::Cancelled);
        QCOMPARE(contents(root + u"/aikido-kyu/k5.mkv"_s), m_video);
        QVERIFY(!QFileInfo::exists(to + u"/aikido-kyu"_s));
    }

    // A folder of the same name at the new place is not overwritten.
    void refusesFullTarget()
    {
        const QString root = shelfWithBundle(u"taken"_s);
        const QString to = m_dir.filePath(u"taken-card"_s);
        QDir().mkpath(to + u"/aikido-kyu"_s);
        QFile other(to + u"/aikido-kyu/other.mkv"_s);
        QVERIFY(other.open(QIODevice::WriteOnly));
        other.close();
        VideoMove move(root, to, {m_id});
        const std::atomic_bool cancel = false;
        QCOMPARE(move.run([](qint64) {}, cancel), VideoMove::Result::Failed);
        QVERIFY(!move.errorString().isEmpty());
        QVERIFY(QFileInfo::exists(to + u"/aikido-kyu/other.mkv"_s));
        QCOMPARE(contents(root + u"/aikido-kyu/k5.mkv"_s), m_video);
    }

    // Storage moves the videos, the shelf finds them at the new place, and back again.
    void storageMovesAndBack()
    {
        const QString root = shelfWithBundle(u"storage"_s);
        BundleShelf shelf(root);
        Storage storage(shelf);
        QCOMPARE(storage.path(), root);
        QVERIFY(storage.reachable());
        QCOMPARE(storage.places().first().toMap().value(u"current"_s).toBool(), true);

        const QString to = m_dir.filePath(u"storage-elsewhere"_s);
        QSignalSpy moved(&storage, &Storage::moved);
        storage.moveTo(to);
        QCOMPARE(storage.state(), Storage::State::Moving);
        QVERIFY(shelf.moving());
        QVERIFY(moved.wait(10000));
        QCOMPARE(storage.state(), Storage::State::Idle);
        QVERIFY(!shelf.moving());
        QCOMPARE(shelf.videoRoot(), to);
        QCOMPARE(shelf.path(u"aikido/k5"_s), to + u"/aikido-kyu/k5.mkv"_s);
        // The place now is a folder of one's own, listed by its path.
        const QVariantMap last = storage.places().last().toMap();
        QCOMPARE(last.value(u"kind"_s).value<Storage::Kind>(), Storage::Kind::Folder);
        QVERIFY(last.value(u"current"_s).toBool());

        storage.moveTo(root);
        QVERIFY(moved.wait(10000));
        QCOMPARE(shelf.path(u"aikido/k5"_s), root + u"/aikido-kyu/k5.mkv"_s);
        QCOMPARE(storage.places().size(), 1);
    }

    // While a bundle loads, nothing moves; after the load's cancel or end it does.
    void storageWaitsForDownload()
    {
        const QString root = shelfWithBundle(u"busy"_s);
        BundleShelf shelf(root);
        shelf.unlock(m_id, u"CODE"_s, QByteArray::fromHex("000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"));
        Storage storage(shelf);
        QSignalSpy moved(&storage, &Storage::moved);
        QNetworkAccessManager network;

        BundleLoad cancelled(shelf, m_id, newVersion(), BundleLoad::Content::Ignored, network, nullptr);
        cancelled.start();
        storage.moveTo(m_dir.filePath(u"busy-elsewhere"_s));
        QCOMPARE(storage.state(), Storage::State::Failed);
        QVERIFY(!storage.errorString().isEmpty());
        QCOMPARE(shelf.videoRoot(), root);
        QVERIFY(QFileInfo::exists(root + u"/aikido-kyu/k5.mkv"_s));
        cancelled.cancel();
        storage.moveTo(m_dir.filePath(u"busy-elsewhere"_s));
        QVERIFY(moved.wait(10000));

        BundleLoad finished(shelf, m_id, newVersion(), BundleLoad::Content::Ignored, network, nullptr);
        QSignalSpy installed(&finished, &BundleLoad::installed);
        finished.start();
        storage.moveTo(root);
        QCOMPARE(storage.state(), Storage::State::Failed);
        QVERIFY(installed.wait(10000));
        storage.moveTo(root);
        QVERIFY(moved.wait(10000));
        QCOMPARE(shelf.videoRoot(), root);
        QVERIFY(!shelf.path(u"test/v"_s).isEmpty());
    }

    // A place that is gone (a card taken out) says so. Gone for good, another place takes over
    // without the videos: the bundles count as removed, their codes stay, so they load again.
    void storageMissingPlace()
    {
        const QString root = shelfWithBundle(u"gone"_s);
        BundleShelf shelf(root, m_dir.filePath(u"gone-card"_s));
        Storage storage(shelf);
        QVERIFY(!storage.reachable());
        QVERIFY(shelf.path(u"aikido/k5"_s).isEmpty());

        storage.moveTo(root);
        QCOMPARE(storage.state(), Storage::State::Idle);
        QCOMPARE(shelf.videoRoot(), root);
        QVERIFY(storage.reachable());
        QCOMPARE(shelf.bundle(m_id).version, 0);
        QCOMPARE(shelf.bundle(m_id).key, QByteArray("key"));

        // A new card's folder does not exist yet: the app makes it, the place is there.
        BundleShelf lost(shelfWithBundle(u"lost"_s), m_dir.filePath(u"lost-card"_s));
        Storage again(lost);
        const QString card = m_dir.filePath(u"new-card/bundles"_s);
        again.moveTo(card);
        QCOMPARE(again.state(), Storage::State::Idle);
        QCOMPARE(lost.videoRoot(), card);
        QVERIFY(again.reachable());
    }

    // A folder the user picks gets a folder of the app's own: nothing else in it is touched.
    void pickedFolderOwnFolder()
    {
        BundleShelf shelf(m_dir.filePath(u"picked"_s));
        Storage storage(shelf);
        const QString picked = m_dir.filePath(u"Videos"_s);
        QCOMPARE(storage.folderPath(QUrl::fromLocalFile(picked)), picked + u"/Mitori"_s);
    }

    // A folder ending in .part that is not a bundle's download does not hold a move up.
    void storageIgnoresForeignPart()
    {
        const QString root = shelfWithBundle(u"foreign"_s);
        BundleShelf shelf(root);
        QDir().mkpath(root + u"/Schnitt.part"_s);
        Storage storage(shelf);
        QSignalSpy moved(&storage, &Storage::moved);
        storage.moveTo(m_dir.filePath(u"foreign-elsewhere"_s));
        QCOMPARE(storage.state(), Storage::State::Moving);
        QVERIFY(moved.wait(10000));
    }
};

QTEST_GUILESS_MAIN(TstStorage)
#include "tst_storage.moc"

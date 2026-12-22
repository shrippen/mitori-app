#include <QFile>
#include <QSettings>
#include <QSignalSpy>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QTest>

#include "updates.h"

using namespace Qt::StringLiterals;

namespace {

QByteArray versions(const QByteArray &version, const QByteArray &url = "https://example.org/v", int format = 1)
{
    return R"({"format": )" + QByteArray::number(format) + R"(, "projects": {"mitori": {"version": ")" + version
           + R"(", "date": "2026-12-01", "url": ")" + url + R"("}}})";
}

} // namespace

class TstUpdates : public QObject
{
    Q_OBJECT

    QTemporaryDir m_dir;

    QUrl source(const QByteArray &data)
    {
        QFile file(m_dir.filePath(u"source.json"_s));
        if (!file.open(QIODevice::WriteOnly)) {
            return {};
        }
        file.write(data);
        return QUrl::fromLocalFile(file.fileName());
    }
    QString cache() const { return m_dir.filePath(u"cache.json"_s); }

    static void checked(Updates &updates)
    {
        QSignalSpy spy(&updates, &Updates::changed);
        updates.check();
        QTRY_VERIFY(spy.size() >= 2);       // loading, then the answer
    }

private slots:
    void initTestCase()
    {
        QStandardPaths::setTestModeEnabled(true);
        QVERIFY(m_dir.isValid());
    }

    void init()
    {
        QSettings().clear();
        QFile::remove(cache());
    }

    void answer_data()
    {
        QTest::addColumn<QByteArray>("data");
        QTest::addColumn<bool>("available");
        QTest::newRow("newer") << versions("0.5.0") << true;
        QTest::newRow("newer, two digits") << versions("0.10.0") << true;
        QTest::newRow("same") << versions("0.4.1") << false;
        QTest::newRow("same, fewer parts") << versions("0.4.1.0") << false;
        QTest::newRow("older") << versions("0.4.0") << false;
        QTest::newRow("no https link") << versions("0.5.0", "http://example.org/v") << false;
        QTest::newRow("other format") << versions("0.5.0", "https://example.org/v", 2) << false;
        QTest::newRow("no JSON") << QByteArray("<html>") << false;
        QTest::newRow("not listed") << QByteArray(R"({"format": 1, "projects": {}})") << false;
    }
    void answer()
    {
        QFETCH(QByteArray, data);
        Updates updates(source(data), cache(), u"0.4.1"_s);
        QVERIFY(!updates.available());
        checked(updates);
        QTEST(updates.available(), "available");
    }

    // The answer stays for a day and without a network; dismissed, it stays away until the next version.
    void keptAndDismissed()
    {
        {
            Updates updates(source(versions("0.5.0")), cache(), u"0.4.1"_s);
            checked(updates);
            QVERIFY(updates.available());
        }
        const QUrl gone(u"file:///nonexistent.json"_s);
        {
            Updates updates(gone, cache(), u"0.4.1"_s);
            QVERIFY(updates.available());
            QSignalSpy spy(&updates, &Updates::changed);
            updates.check();
            QVERIFY(!spy.wait(200));
            updates.dismiss();
            QVERIFY(!updates.available());
        }
        {
            Updates updates(gone, cache(), u"0.4.1"_s);
            QVERIFY(!updates.available());
        }
        QFile::remove(cache());
        QSettings().remove(u"updates/asked"_s);     // a day later
        Updates updates(source(versions("0.6.0")), cache(), u"0.4.1"_s);
        checked(updates);
        QVERIFY(updates.available());
        QCOMPARE(updates.latestVersion(), u"0.6.0"_s);
    }

    // An answer of no use counts as well: no second request that day, not after a restart either.
    void failureWaits()
    {
        for (int start = 0; start < 2; ++start) {
            Updates updates(source("<html>"), cache(), u"0.4.1"_s);
            if (start == 0) {
                checked(updates);
            }
            QSignalSpy spy(&updates, &Updates::changed);
            updates.check();
            QVERIFY(!spy.wait(200));
        }
    }

    // Switched off, nothing is asked and nothing shows.
    void switchedOff()
    {
        Updates updates(source(versions("0.5.0")), cache(), u"0.4.1"_s);
        updates.setEnabled(false);
        QSignalSpy spy(&updates, &Updates::changed);
        updates.check();
        QVERIFY(!spy.wait(200));
        QVERIFY(!QFile::exists(cache()));
        updates.setEnabled(true);
        QTRY_VERIFY(updates.available());
    }
};

QTEST_GUILESS_MAIN(TstUpdates)
#include "tst_updates.moc"

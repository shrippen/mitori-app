#pragma once

#include <QDateTime>
#include <QLocale>
#include <QDir>
#include <QHash>
#include <QMap>
#include <QPointer>
#include <QSet>
#include <QTcpServer>
#include <QTcpSocket>
#include <QTemporaryDir>
#include <QTest>
#include <QTimer>
#include <QUrl>

#include <functional>
#include <memory>

#include "practicelog.h"
#include "secretstore.h"
#include "sync.h"

// What the sync tests (tst_sync, tst_syncfolder) stand on: a server, a key store and devices.

using namespace Qt::StringLiterals;

// A WebDAV server in memory, enough for WebDav: MKCOL, PROPFIND (depth 1), GET, PUT, DELETE, Basic auth.
// One request per connection.
class FakeDav : public QTcpServer
{
public:
    QSet<QString> folders{u"/dav"_s};
    QMap<QString, QByteArray> files;
    QDateTime clock;                            // the server's; not set: this computer's
    QHash<QString, QDateTime> modified;         // of a file older than now
    QByteArray auth = "Basic " + QByteArray("ich:geheim").toBase64();
    int requests = 0;

    FakeDav()
    {
        listen(QHostAddress::LocalHost);
        connect(this, &QTcpServer::newConnection, this, [this] {
            QTcpSocket *s = nextPendingConnection();
            connect(s, &QTcpSocket::readyRead, s, [this, s] { take(s); });
            connect(s, &QTcpSocket::disconnected, s, &QObject::deleteLater);
        });
    }

    QString url() const { return u"http://127.0.0.1:%1/dav/Mitori/"_s.arg(serverPort()); }

private:
    QHash<QTcpSocket *, QByteArray> m_in;

    static QString trimmed(QString p)
    {
        while (p.size() > 1 && p.endsWith(u'/')) {
            p.chop(1);
        }
        return p;
    }

    // As every server writes it (RFC 9110): "Tue, 22 Dec 2026 14:58:00 GMT".
    static QByteArray httpDate(const QDateTime &at)
    {
        return QLocale::c().toString(at.toUTC(), QStringLiteral("ddd, dd MMM yyyy HH:mm:ss")).toLatin1() + " GMT";
    }

    static QString parentOf(const QString &p) { return p.section(u'/', 0, -2); }

    void answer(QTcpSocket *s, int status, const QByteArray &body = {}, const QByteArray &type = "text/plain")
    {
        QByteArray head = "HTTP/1.1 " + QByteArray::number(status) + " X\r\nDate: "
                          + httpDate(clock.isValid() ? clock : QDateTime::currentDateTimeUtc())
                          + "\r\nContent-Length: "
                          + QByteArray::number(body.size()) + "\r\nContent-Type: " + type + "\r\nConnection: close\r\n\r\n";
        s->write(head + body);
        s->disconnectFromHost();
    }

    void take(QTcpSocket *s)
    {
        QByteArray &in = m_in[s];
        in += s->readAll();
        const qsizetype end = in.indexOf("\r\n\r\n");
        if (end < 0) {
            return;
        }
        const QList<QByteArray> lines = in.left(end).split('\n');
        QHash<QByteArray, QByteArray> headers;
        for (qsizetype i = 1; i < lines.size(); ++i) {
            const QByteArray l = lines.at(i).trimmed();
            const qsizetype colon = l.indexOf(':');
            headers.insert(l.left(colon).toLower(), l.mid(colon + 1).trimmed());
        }
        const qsizetype length = headers.value("content-length").toLongLong();
        if (in.size() < end + 4 + length) {
            return;
        }
        const QByteArray body = in.mid(end + 4, length);
        const QList<QByteArray> first = lines.first().trimmed().split(' ');
        m_in.remove(s);
        ++requests;

        if (headers.value("authorization") != auth) {
            answer(s, 401);
            return;
        }
        serve(s, first.at(0), trimmed(QUrl::fromPercentEncoding(first.at(1))), body);
    }

    void serve(QTcpSocket *s, const QByteArray &verb, const QString &path, const QByteArray &body)
    {
        if (verb == "MKCOL") {
            return answer(s, makeFolder(path));
        }
        if (verb == "PUT") {
            return answer(s, putFile(path, body));
        }
        if (verb == "DELETE") {
            return answer(s, files.remove(path) > 0 ? 204 : 404);
        }
        if (verb == "GET") {
            return files.contains(path) ? answer(s, 200, files.value(path), "application/octet-stream") : answer(s, 404);
        }
        if (verb == "PROPFIND") {
            return folders.contains(path) ? answer(s, 207, listing(path), "application/xml") : answer(s, 404);
        }
        answer(s, 405);
    }

    int makeFolder(const QString &path)
    {
        if (folders.contains(path) || files.contains(path)) {
            return 405;
        }
        if (!folders.contains(parentOf(path))) {
            return 409;
        }
        folders.insert(path);
        return 201;
    }

    int putFile(const QString &path, const QByteArray &body)
    {
        if (!folders.contains(parentOf(path))) {
            return 409;
        }
        const bool known = files.contains(path);
        files.insert(path, body);
        return known ? 204 : 201;
    }

    enum class Kind { Folder, File };

    QByteArray item(const QString &p, Kind kind, qint64 size) const
    {
        const QDateTime at = modified.value(p, QDateTime::currentDateTimeUtc());
        const bool folder = kind == Kind::Folder;
        return "<d:response><d:href>" + QUrl::toPercentEncoding(p, "/") + (folder ? "/" : "")
               + "</d:href><d:propstat><d:prop><d:resourcetype>" + (folder ? "<d:collection/>" : "")
               + "</d:resourcetype><d:getlastmodified>" + httpDate(at)
               + "</d:getlastmodified><d:getcontentlength>" + QByteArray::number(size)
               + "</d:getcontentlength></d:prop></d:propstat></d:response>";
    }

    // The folder and what is right in it (depth 1).
    QByteArray listing(const QString &path) const
    {
        QByteArray xml = "<?xml version=\"1.0\"?><d:multistatus xmlns:d=\"DAV:\">" + item(path, Kind::Folder, 0);
        for (const QString &f : folders) {
            if (parentOf(f) == path) {
                xml += item(f, Kind::Folder, 0);
            }
        }
        for (auto it = files.cbegin(); it != files.cend(); ++it) {
            if (parentOf(it.key()) == path) {
                xml += item(it.key(), Kind::File, it.value().size());
            }
        }
        return xml + "</d:multistatus>";
    }
};

// A key store in memory, late as the real one. `answer` is what it says; with `held` it waits for
// release(), like a wallet waiting to be unlocked. It can also lie as the real ones do:
//   losesWrites   says Ok, stores nothing (KWallet: writePassword fails, QtKeychain reports no error)
//   readsEmpty    says Ok with no text (KWallet: readPassword fails)
//   hidesEntry    says NotFound though it has it (libsecret: unlocking refused; another backend)
class FakeSecretStore : public SecretStore
{
public:
    QHash<QString, QString> entries;
    Result answer = Result::Ok;
    bool held = false;
    bool losesWrites = false;
    bool readsEmpty = false;
    bool hidesEntry = false;
    int asked = 0;

    void read(const QString &key, QObject *context, ReadDone done) override
    {
        ++asked;
        respond(context, [this, key, done = std::move(done)] {
            if (readsEmpty) {
                done(Result::Ok, QString());
                return;
            }
            const bool hidden = hidesEntry || !entries.contains(key);
            const Result result = answer == Result::Ok && hidden ? Result::NotFound : answer;
            done(result, result == Result::Ok ? entries.value(key) : QString());
        });
    }

    void write(const QString &key, const QString &secret, QObject *context, WriteDone done) override
    {
        ++asked;
        respond(context, [this, key, secret, done = std::move(done)] {
            if (answer == Result::Ok && !losesWrites) {
                entries.insert(key, secret);
            }
            done(answer);
        });
    }

    void release()
    {
        held = false;
        for (const auto &answerNow : std::exchange(m_held, {})) {
            answerNow();
        }
    }

private:
    QList<std::function<void()>> m_held;

    void respond(QObject *context, std::function<void()> answerNow)
    {
        if (held) {
            m_held << [guard = QPointer(context), answerNow] {
                if (guard) {
                    answerNow();
                }
            };
            return;
        }
        QTimer::singleShot(0, context, answerNow);
    }
};

// A sync test: devices as folders of their own, and what is looked at after a sync.
class SyncBench : public QObject
{
protected:
    QTemporaryDir m_dir;

    struct Device {
        QString practice;
        QString courses;
        QString media;
        QString folder;
        std::shared_ptr<FakeSecretStore> store = std::make_shared<FakeSecretStore>();
    };

    Device device(const QString &name) const
    {
        const QString root = m_dir.filePath(name);
        QDir().mkpath(root);
        return {root + u"/mitori.sqlite"_s, root + u"/lehrgaenge.sqlite"_s, root + u"/medien"_s, root + u"/sync"_s};
    }

    static bool synced(Sync &sync)
    {
        if (!sync.syncNow()) {
            return false;
        }
        const auto waits = [&] { return sync.errorString().contains(u"Waiting"_s); };   // for the key store
        if (!QTest::qWaitFor([&] { return !sync.busy() && !waits(); }, 20000)) {
            return false;
        }
        return sync.errorString().isEmpty();
    }

    // The texts of the notes that are not deleted, sorted.
    static QStringList texts(const QString &practice)
    {
        PracticeLog log;
        log.open(practice);
        QStringList list;
        for (const PracticeLog::Note &n : log.allNotes()) {
            list << n.text;
        }
        list.sort();
        return list;
    }

    static QDateTime now()
    {
        QTest::qWait(5);        // a later millisecond than the last step
        return QDateTime::currentDateTimeUtc();
    }

    static void change(const QString &practice, const QString &uid, const QString &text)
    {
        PracticeLog log;
        QVERIFY(log.open(practice));
        QVERIFY(log.changeNote(uid, text, now()));
    }
};

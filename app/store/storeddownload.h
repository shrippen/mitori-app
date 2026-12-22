#pragma once

#include <QDateTime>
#include <QObject>
#include <QString>
#include <QUrl>

#include <functional>

class QNetworkAccessManager;
class QNetworkReply;

// A small file from the network, kept on the device: what was loaded last is there at once and
// offline. The course calendar, the list of the video bundles, the newest version.
//
//   readFile()  file  ──take──► Ready
//   reload()    source ─take──► good: into the file, Ready     bad: the file stays, Failed
//
// `take` reads the data into its owner; false for data that is none (an error page, another
// format). Then the owner keeps what it has.
class StoredDownload : public QObject
{
    Q_OBJECT

public:
    enum class State { Empty, Loading, Ready, Failed };
    // Older: only when the last load is older than `freshSeconds`.
    enum class Reload { Always, Older };
    using Take = std::function<bool(const QByteArray &data)>;

    StoredDownload(const QUrl &source, const QString &file, qint64 freshSeconds, Take take, QObject *parent = nullptr);

    void readFile();
    void reload(Reload when);

    State state() const { return m_state; }
    // UTC; invalid when never loaded.
    QDateTime loaded() const { return m_loaded; }

signals:
    void changed();

private:
    void received(QNetworkReply *reply);
    void setState(State state);

    QUrl m_source;
    QString m_file;
    qint64 m_freshSeconds;
    Take m_take;
    QNetworkAccessManager *m_network = nullptr;
    State m_state = State::Empty;
    QDateTime m_loaded;
};

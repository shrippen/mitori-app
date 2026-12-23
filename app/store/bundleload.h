#pragma once

#include <QCryptographicHash>
#include <QElapsedTimer>
#include <QFile>
#include <QJsonObject>
#include <QList>
#include <QObject>
#include <QPointer>
#include <QUrl>
#include <memory>

#include "bundlecrypto.h"
#include "bundleshelf.h"

class QNetworkAccessManager;
class QNetworkReply;

// Loads one version of a bundle onto the device: its files one after another, each checked and
// decrypted while it comes, then all of them in place of the version before.
//
//   start() ─► file ─► file ─► … ─► <id>.part becomes <id>, the shelf names it ─► installed()
//                └── any problem: <id>.part goes, the loaded version stays ─────► failed(…)
//
// The order: a Lernpaket's content, the subtitles, the videos. The small ones come first, so that a
// damaged one fails before the large files load.
class BundleLoad : public QObject
{
    Q_OBJECT

public:
    // Whether the content a Lernpaket names is loaded too.
    enum class Content { Ignored, Loaded };
    enum class Problem {
        Device,             // a file cannot be written here
        FileName,           // the manifest names a file that cannot be loaded
        Network,            // `detail` says what
        DamagedContent,
        DamagedVideo,
        ForeignContent,     // the content is another package's
        NewerContent        // in a format this version does not know
    };

    // `entry`: the bundle in the manifest. Its key is on the shelf (unlocked).
    BundleLoad(BundleShelf &shelf, const QString &id, const QJsonObject &entry, Content content,
               QNetworkAccessManager &network, QObject *parent);
    ~BundleLoad() override;

    void start();
    // Stops; what was loaded before stays. No signal follows.
    void cancel();
    double progress() const;

    // Whether this version knows the format of the content an entry names.
    static bool knowsContent(const QJsonObject &entry);
    // Clears up what a crash while loading or installing left behind.
    static void repair(const BundleShelf &shelf, const QString &id);
    // Whether a load runs for any of the shelf's bundles (the videos may not move then).
    static bool loading(const BundleShelf &shelf);

signals:
    void progressed();
    void installed();
    // `outdated`: the server has the file no more, the next try needs the new manifest.
    void failed(BundleLoad::Problem problem, const QString &detail, bool outdated);

private:
    enum class Kind { Content, Subtitle, Video };

    // A file to load, as the manifest names it.
    struct Item {
        Kind kind = Kind::Video;
        QJsonObject entry;
        QString video;              // the video's key; a subtitle's too
        QString videoFile;          // a subtitle's video file: its own name comes from it
    };

    static qint64 sizeOf(const Item &item);
    static bool loadable(const Item &item);
    QString plainName(const QString &file) const;
    QString nameOf(const Item &item) const;

    void next();
    void install();
    void request(const Item &item);
    void receive();
    void finish();
    bool keep(const Item &item);
    bool readContent();
    void fail(Problem problem, const QString &detail = {}, bool outdated = false);

    BundleShelf &m_shelf;
    QNetworkAccessManager &m_network;
    const QString m_id;
    const int m_version;
    const QString m_folder;                 // the bundle's; the new version gathers in <folder>.part
    QList<Item> m_items;                    // still to load, first one now

    // What the shelf gets to know.
    QHash<QString, QString> m_files;
    QStringList m_cropped;
    BundleShelf::Cuts m_cuts;
    BundleShelf::Subtitles m_subtitles;
    QJsonObject m_content;

    // The file loading now.
    QPointer<QNetworkReply> m_reply;
    std::unique_ptr<QFile> m_part;
    std::unique_ptr<BundleCrypto::Decryptor> m_decryptor;
    QCryptographicHash m_sha{QCryptographicHash::Sha256};
    qint64 m_received = 0;

    qint64 m_done = 0;                      // bytes of the files already loaded
    qint64 m_total = 0;
    QElapsedTimer m_shown;                  // since the last progress report
};

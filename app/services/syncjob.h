#pragma once

#include "syncaccount.h"
#include "tablemerge.h"
#include "webdav.h"

#include <QDateTime>
#include <QHash>
#include <QList>
#include <QString>
#include <QStringList>

// One sync with the WebDAV folder, start to end (plain C++, it runs on a thread of its own):
//
//   <folder>/geraete/<id>.zip   each device's data without media (BackupArchive)
//   <folder>/medien/<name>      every photo and voice note, once
//
//   1  folders made, both listed
//   2  every other device's archive merged in (TableMerge; a row changed on both sides since the
//      last sync is a conflict, held until the user chooses)
//   3  media the merged rows name fetched; media of this device the folder lacks sent
//   4  this device's archive sent
//   5  media no device names any more, and old enough, deleted from the folder
//
// An archive this Mitori cannot read (damaged, or of a newer version) does not stop 1 to 3: what the
// others sent comes in. But 4 and 5 wait until all can be read. Sent unread, a note changed on both
// sides would look agreed to the other device, and one of the two texts would be lost.
namespace SyncJob {

struct Input {
    WebDav::Account account;
    QString id;                 // this device's sync id
    QString name;               // and its name for the others
    QString rowsDevice;         // the rows' device id (manifest)
    QHash<QString, QDateTime> base;         // each note's and entry's `changed` at the last sync
    QList<TableMerge::Conflict> held;
    QString practice;           // the device's files
    QString courses;
    QString media;
    QString work;               // a folder for the downloads
    SyncAccount::Sent sent;     // this device's archive is to lie in the folder
    QStringList forget;         // devices whose archives go from the folder when still damaged
};

struct Output {
    bool ok = false;
    QString error;
    QDateTime started;          // UTC
    bool sent = false;          // this device's archive went up: every other one was read
    bool stored = false;        // it lies in the folder, from now or from before
    QHash<QString, QDateTime> base;         // the next sync's base: as uploaded, or as agreed with those read
    QList<SyncAccount::Device> devices;     // the other devices in the folder
    QList<TableMerge::Conflict> conflicts;  // open after this sync
    int received = 0;           // rows added or changed here
};

Output run(const Input &input);

// A file in the folder that no device names is deleted when it is older than this: a device may have
// sent a photo and not yet the archive that names it.
constexpr int kMediaGraceDays = 30;

}

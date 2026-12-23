#pragma once

#include "tablemerge.h"

#include <QDateTime>
#include <QHash>
#include <QList>
#include <QString>

// Everything the user wrote: the practice log and the course book, always copied, merged and
// replaced together (the backup and the sync).
//
//   snapshot(to)        a consistent copy of both files
//   merge(other, …)     the other pair's rows into this one (TableMerge)
//   replace(other)      the other pair's rows instead of this one's, all or nothing
//
// Both databases open for one call only: the app holds its own connections.
class UserData
{
public:
    struct Files {
        QString practice;
        QString courses;
    };

    // What a merge did, or would do.
    struct Merged {
        TableMerge::Result log;
        TableMerge::Result book;

        // The media files the rows name after it, and those they named before and no more.
        QStringList media() const { return log.media + book.media; }
        QStringList orphans() const { return log.orphans + book.orphans; }
        // For replace(): the media the other's rows name, and those the rows here name.
        QStringList theirMedia() const { return log.theirMedia + book.theirMedia; }
        QStringList mine() const { return log.mine + book.mine; }
        QList<TableMerge::Conflict> conflicts() const { return log.conflicts + book.conflicts; }
        // Rows added or changed here.
        int received() const;
    };

    // What a conflict's row keeps: "Both" adds the other text as a new note or entry beside it.
    enum class Keep { Mine, Theirs, Both };

    explicit UserData(const Files &files)
        : m_files(files)
    {
    }

    bool snapshot(const Files &to);
    bool merge(const Files &other, TableMerge::Mode mode, Merged *merged, const TableMerge::Watch &watch = {});
    // TableMerge::replace of both files; `other` of this app's schema, this pair migrated (merge()).
    bool replace(const Files &other);
    // Each note's and entry's `changed` (TableMerge::Watch::base); empty with an error.
    QHash<QString, QDateTime> versions();

    // Whether a conflict is about a note of a technique (else about a notebook's entry).
    static bool aboutNote(const TableMerge::Conflict &c);
    // The conflicts with "mine" as each row is now: changed again after the sync, that is what a
    // choice keeps or drops. Unchanged when the files cannot be read.
    QList<TableMerge::Conflict> current(QList<TableMerge::Conflict> conflicts) const;
    // The choice as a new change (`at`): it wins on every device at the next sync.
    bool resolve(const TableMerge::Conflict &c, Keep keep, const QDateTime &at, const QString &device);

    QString errorString() const { return m_error; }

private:
    Files m_files;
    QString m_error;
};

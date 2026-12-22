#pragma once

#include "tablemerge.h"

#include <QDateTime>
#include <QHash>
#include <QString>

// Everything the user wrote: the practice log and the course book, always copied and merged
// together (the backup and the sync).
//
//   snapshot(to)        a consistent copy of both files
//   merge(other, …)     the other pair's rows into this one (TableMerge)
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
        QList<TableMerge::Conflict> conflicts() const { return log.conflicts + book.conflicts; }
        // Rows added or changed here.
        int received() const;
    };

    explicit UserData(const Files &files)
        : m_files(files)
    {
    }

    bool snapshot(const Files &to);
    bool merge(const Files &other, TableMerge::Mode mode, Merged *merged, const TableMerge::Watch &watch = {});
    // Each note's and entry's `changed` (TableMerge::Watch::base); empty with an error.
    QHash<QString, QDateTime> versions();

    QString errorString() const { return m_error; }

private:
    Files m_files;
    QString m_error;
};

#pragma once

#include <QDir>
#include <QFileInfo>
#include <QStorageInfo>
#include <QString>

// The disk a folder lies on, or will lie on: the folder may not exist yet (the shelf's comes with
// the first bundle, a new place with the first copy), so the nearest one that does is asked.
namespace DiskSpace {

inline QStorageInfo disk(const QString &path)
{
    QString p = QDir::cleanPath(path);
    while (!QFileInfo::exists(p) && QFileInfo(p).absolutePath() != p) {
        p = QFileInfo(p).absolutePath();
    }
    return QStorageInfo(p);
}

inline qint64 freeAt(const QString &path)
{
    return disk(path).bytesAvailable();
}

inline bool sameDisk(const QString &a, const QString &b)
{
    return disk(a).device() == disk(b).device();
}

}

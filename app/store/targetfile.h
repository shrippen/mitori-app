#pragma once

#include <QString>
#include <QUrl>

#include <functional>

class QIODevice;

// A file the user chose to write to (a backup, a notebook export): a local file, or a content://
// URL from Android's file picker (QFile opens both there).
class TargetFile
{
public:
    // Writes the content; false when it could not, with its own reason in `why` or none (then the
    // file's error is taken).
    using Writer = std::function<bool(QIODevice *out, QString *why)>;

    // Fills the file; empty when all is written, else why not. A full disk counts, although it
    // shows only when the last pieces are flushed. After a failure no half-written file is left,
    // and a file that could not be opened stays as it was.
    static QString write(const QUrl &target, const Writer &writer);
};

#include "targetfile.h"

#include <QFile>
#include <QFileInfo>

QString TargetFile::write(const QUrl &target, const Writer &writer)
{
    QFile file(target.isLocalFile() ? target.toLocalFile() : target.toString());
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        return file.errorString();
    }

    QString why;
    if ((!writer(&file, &why) || !file.flush()) && why.isEmpty()) {
        why = file.errorString();           // before close(), which may reset it
    }
    file.close();
    if (why.isEmpty() && file.error() != QFileDevice::NoError) {
        why = file.errorString();
    }

    // A broken archive must not look like a good one. Only a real file: never /dev/full.
    if (!why.isEmpty() && target.isLocalFile() && QFileInfo(file).isFile()) {
        file.remove();
    }
    return why;
}

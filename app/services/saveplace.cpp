#include "saveplace.h"

#include <QFileInfo>

#include "appbuild.h"
#include "typedpath.h"

namespace {
constexpr auto kSuffix = "zip";         // the dialog saves ZIP archives
}

bool SavePlace::asksItself() const
{
    return AppBuild::ownFileDialog();
}

QUrl SavePlace::resolve(const QUrl &picked, const QUrl &folder) const
{
    // A portal's path is the granted file, Android's a content URL: nothing to read into them, and
    // another name would be written as a hidden file.
    if (!asksItself()) {
        return picked;
    }
    return TypedPath::resolve(picked, folder, kSuffix);
}

bool SavePlace::taken(const QUrl &target) const
{
    return asksItself() && target.isLocalFile() && QFileInfo(target.toLocalFile()).isFile();
}

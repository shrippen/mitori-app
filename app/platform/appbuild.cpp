#include "appbuild.h"

#include <QtEnvironmentVariables>

#ifdef Q_OS_ANDROID

bool AppBuild::hasMaterial()
{
    return true;
}

// app/CMakeLists.txt, QT_ANDROID_EXTRA_LIBS.
QStringList AppBuild::licences()
{
    return {QStringLiteral(":/licences/openssl/ATTRIBUTION.txt"), QStringLiteral(":/licences/openssl/LICENSE.txt"),
            QStringLiteral(":/licences/libomp/ATTRIBUTION.txt"), QStringLiteral(":/licences/libomp/LICENSE.TXT")};
}

bool AppBuild::ownFileDialog()
{
    return false;
}

#else

bool AppBuild::hasMaterial()
{
    return false;
}

QStringList AppBuild::licences()
{
    return {};
}

bool AppBuild::ownFileDialog()
{
    return !qEnvironmentVariableIsSet("FLATPAK_ID");
}

#endif

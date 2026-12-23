#pragma once

#include <QStringList>

// What the app is made of on this platform, where nothing but the platform decides it.
namespace AppBuild {

// Material is Android's style; only the APK carries it.
bool hasMaterial();
// The licence texts of what only this platform's package carries (resources).
QStringList licences();
// Whether a save dialog is Qt's own: not Android's picker, not the portal's of a Flatpak.
bool ownFileDialog();

}

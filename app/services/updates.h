#pragma once

#include <QObject>
#include <QString>
#include <QTimer>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

#include "storeddownload.h"

// Says that a newer Mitori is out, for the builds no store updates (APK, AppImage, Flatpak from the
// release page). A plain GET of versions.json, once a day at most, nothing sent; a hint with a
// link, never a download. A failed load stays silent. Off in Settings, in the demo, and in a
// build with MITORI_UPDATE_CHECK=OFF (a store's).
//
//   versions.json ──► latestVersion, latestUrl ── newer than this one, not dismissed ──► available
class Updates : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    // This build checks at all.
    Q_PROPERTY(bool supported READ supported CONSTANT)
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY changed)
    Q_PROPERTY(bool available READ available NOTIFY changed)
    Q_PROPERTY(QString latestVersion READ latestVersion NOTIFY changed)
    Q_PROPERTY(QUrl latestUrl READ latestUrl NOTIFY changed)

public:
    explicit Updates(QObject *parent = nullptr);
    // For tests: a source, a file and an installed version of their own.
    Updates(const QUrl &source, const QString &file, const QString &version, QObject *parent = nullptr);

    bool supported() const;
    bool enabled() const;
    void setEnabled(bool on);
    bool available() const;
    QString latestVersion() const { return m_latest; }
    QUrl latestUrl() const { return m_url; }

    // Asks when the last request, also a failed one, is a day old; again by itself while the app stays open.
    Q_INVOKABLE void check();
    // No hint until the next version.
    Q_INVOKABLE void dismiss();

signals:
    void changed();

private:
    bool take(const QByteArray &data);

    QString m_version;
    QString m_latest;
    QUrl m_url;
    StoredDownload m_download;
    QTimer m_again;
};

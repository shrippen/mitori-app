#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

class Lessons;

// The Lernpakete for QML: the installed packages and their techniques (Lessons). A package's
// technique ids are "lern/<package>/<id>".
class Library : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    // Installed packages by title: {id, title, text, sparte, count, videos [{video, title}]}. Follows
    // a package that came or went, and a change of language.
    Q_PROPERTY(QVariantList packages READ packages NOTIFY changed)

public:
    explicit Library(QObject *parent = nullptr);
    // For tests: other lessons.
    explicit Library(const Lessons &lessons, QObject *parent = nullptr);

    QVariantList packages() const;

    // Whether this is a Lernpaket's technique, also of a package that is not installed.
    Q_INVOKABLE bool isLesson(const QString &id) const;
    // The rows of a package in order (group and entry, as Programme::entries()); see Lessons::rows().
    Q_INVOKABLE QVariantList rows(const QString &package) const;
    // The installed packages' entries that name this exam-programme technique (Lessons::related()).
    Q_INVOKABLE QVariantList related(const QString &programmeId) const;
    // The rows the player's list around a technique is taken from (playlists.js): its package's, or
    // the technique alone if its package is not installed; empty for an unknown id.
    Q_INVOKABLE QVariantList rowsAround(const QString &id) const;

signals:
    void changed();

private:
    const Lessons &m_lessons;
};

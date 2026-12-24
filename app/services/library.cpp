#include "library.h"

#include "catalog.h"
#include "lessons.h"

Library::Library(QObject *parent)
    : Library(Lessons::shared(), parent)
{
}

Library::Library(const Lessons &lessons, QObject *parent)
    : QObject(parent)
    , m_lessons(lessons)
{
    connect(&lessons, &Lessons::changed, this, &Library::changed);
    // The packages' texts follow the language.
    connect(&Catalog::notifier(), &CatalogNotifier::dataLanguageChanged, this, &Library::changed);
}

QVariantList Library::packages() const
{
    return m_lessons.packages();
}

bool Library::isLesson(const QString &id) const
{
    return id.startsWith(QLatin1String(Lessons::kPrefix));
}

QVariantList Library::rows(const QString &package) const
{
    return m_lessons.rows(package);
}

QVariantList Library::related(const QString &programmeId) const
{
    return m_lessons.related(programmeId);
}

QVariantList Library::rowsAround(const QString &id) const
{
    const QVariantMap entry = m_lessons.entry(id);
    if (entry.isEmpty()) {
        return {};
    }

    const QVariantList rows = m_lessons.rows(entry.value(QStringLiteral("package")).toString());
    return rows.isEmpty() ? QVariantList{entry} : rows;
}

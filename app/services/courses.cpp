#include "courses.h"

#include "device.h"
#include "mediastore.h"
#include "notebookexport.h"
#include "sharefile.h"
#include "targetfile.h"
#include "devicecalendar.h"
#include "programme.h"

#include <QCryptographicHash>
#include <QDir>
#include <QFileInfo>
#include <QLocale>
#include <QRegularExpression>
#include <QSet>
#include <QStandardPaths>

namespace {

// A notebook's folder for its copy to share; a hash, as a uid from a calendar may hold anything.
QString copyFolder(const QString &uid)
{
    const QByteArray hash = QCryptographicHash::hash(uid.toUtf8(), QCryptographicHash::Sha1).toHex();
    return QDir(ShareFile::folder()).filePath(QString::fromLatin1(hash));
}


// The association's public course calendar.
const QUrl kCalendar(QStringLiteral("https://cal.arianw.de/dav/calendars/shinki/Lehrgaenge?export"));
// A load counts as fresh for this long (Reload::Older): opening the page often costs no traffic.
constexpr qint64 kFreshSeconds = 6 * 60 * 60;

QString dataDir()
{
    return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
}

} // namespace

QVariantMap Courses::courseMap(const CourseBook::Course &c, int entries) const
{
    return {{QStringLiteral("uid"), c.uid},
            {QStringLiteral("calendarUid"), c.calendarUid},
            {QStringLiteral("title"), c.title},
            {QStringLiteral("first"), c.first.toString(Qt::ISODate)},
            {QStringLiteral("last"), c.last.toString(Qt::ISODate)},
            {QStringLiteral("place"), c.place},
            {QStringLiteral("teacher"), c.teacher},
            {QStringLiteral("info"), c.info},
            {QStringLiteral("announcement"), c.announcement},
            {QStringLiteral("entries"), entries},
            {QStringLiteral("examDiscipline"), c.examDiscipline},
            {QStringLiteral("examGrade"), c.examGrade},
            {QStringLiteral("examName"), m_catalog.examTitle(c.examDiscipline, c.examGrade)}};
}

// MITORI_COURSES_CALENDAR: another source (tests: a local file).
Courses::Courses(QObject *parent)
    : Courses(defaultPath(),
              qEnvironmentVariableIsSet("MITORI_COURSES_CALENDAR") ? QUrl(qEnvironmentVariable("MITORI_COURSES_CALENDAR")) : kCalendar,
              dataDir() + QStringLiteral("/lehrgaenge.ics"), Catalog::bundled(), parent)
{
}

Courses::Courses(const QString &path, const QUrl &calendar, const QString &cache, const Catalog &catalog, QObject *parent)
    : QObject(parent)
    , m_catalog(catalog)
    , m_language(Catalog::language())
    , m_data(std::make_unique<CourseData>())
    , m_calendar(calendar, cache, kFreshSeconds, [this](const QByteArray &data) { return takeCalendar(data); })
{
    // The book's changes and errors are this service's; a saved one may change a calendar row.
    connect(m_data.get(), &CourseData::changed, this, &Courses::changed);
    connect(m_data.get(), &CourseData::written, this, &Courses::calendarChanged);      // the rows show their notebook
    connect(m_data.get(), &CourseData::errorChanged, this, &Courses::errorChanged);

    // The grades' names follow the data's language: a change of it is a change here.
    connect(&Catalog::notifier(), &CatalogNotifier::languageChanged, this, [this] {
        if (m_language == Catalog::language()) {
            return;
        }
        m_language = Catalog::language();
        m_data->touch();
    });

    QDir().mkpath(QFileInfo(path).absolutePath());
    m_data->open(path, tr("The course notebooks could not be opened: %1"));
    connect(&m_calendar, &StoredDownload::changed, this, &Courses::calendarChanged);
    m_calendar.readFile();
}

Courses::~Courses() = default;

QString Courses::defaultPath()
{
    return dataDir() + QStringLiteral("/lehrgaenge.sqlite");
}

QString Courses::teacherOf(const QString &description)
{
    static const QRegularExpression with(QStringLiteral("^\\s*mit\\s+(.+?)\\s*$"), QRegularExpression::CaseInsensitiveOption);
    const QRegularExpressionMatch m = with.match(description.section(QLatin1Char('\n'), 0, 0));
    return m.hasMatch() ? m.captured(1) : QString();
}

void Courses::reload(Reload when)
{
    m_calendar.reload(StoredDownload::Reload(when));
}

void Courses::refresh()
{
    dropGoneCopies();
    m_data->touch();
    emit calendarChanged();
}

// A calendar without events (an error page, an empty answer) does not replace the one on the
// device.
bool Courses::takeCalendar(const QByteArray &data)
{
    const QList<IcsReader::Event> events = IcsReader::read(data);
    if (events.isEmpty()) {
        return false;
    }
    m_events = events;
    return true;
}

QVariantList Courses::upcoming() const
{
    // Notebooks by their event, so a row shows its notes.
    QHash<QString, QString> notebookOf;
    const QHash<QString, int> counts = m_data->isOpen() ? m_data->book().entryCounts() : QHash<QString, int>();
    QHash<QString, int> entriesOf;
    if (m_data->isOpen()) {
        for (const CourseBook::Course &c : m_data->book().courses()) {
            if (!c.calendarUid.isEmpty()) {
                notebookOf.insert(c.calendarUid, c.uid);
                entriesOf.insert(c.calendarUid, counts.value(c.uid));
            }
        }
    }

    QList<IcsReader::Event> coming;
    const QDate today = QDate::currentDate();
    for (const IcsReader::Event &e : m_events) {
        if (e.last >= today) {
            coming << e;
        }
    }
    std::stable_sort(coming.begin(), coming.end(), [](const auto &a, const auto &b) { return a.first < b.first; });

    QVariantList result;
    for (const IcsReader::Event &e : coming) {
        result << QVariantMap{{QStringLiteral("uid"), e.uid},
                              {QStringLiteral("title"), e.title},
                              {QStringLiteral("first"), e.first.toString(Qt::ISODate)},
                              {QStringLiteral("last"), e.last.toString(Qt::ISODate)},
                              {QStringLiteral("place"), e.place},
                              {QStringLiteral("teacher"), teacherOf(e.description)},
                              {QStringLiteral("info"), e.description},
                              {QStringLiteral("announcement"), e.announcement},
                              {QStringLiteral("notebook"), notebookOf.value(e.uid)},
                              {QStringLiteral("entries"), entriesOf.value(e.uid)}};
    }
    return result;
}

QVariantList Courses::notebooks() const
{
    QVariantList result;
    if (!m_data->isOpen()) {
        return result;
    }
    const QHash<QString, int> counts = m_data->book().entryCounts();
    for (const CourseBook::Course &c : m_data->book().courses()) {
        result << courseMap(c, counts.value(c.uid));
    }
    return result;
}

QVariantMap Courses::notebook(const QString &uid) const
{
    if (!m_data->isOpen()) {
        return {};
    }
    for (const CourseBook::Course &c : m_data->book().courses()) {
        if (c.uid == uid) {
            return courseMap(c, m_data->book().entryCounts().value(uid));
        }
    }
    return {};
}

QString Courses::notebookFor(const QString &eventUid)
{
    if (!m_data->isOpen()) {
        return {};
    }
    const CourseBook::Course known = m_data->book().courseForEvent(eventUid);
    if (!known.uid.isEmpty()) {
        return known.uid;
    }
    const auto it = std::find_if(m_events.cbegin(), m_events.cend(), [&](const auto &e) { return e.uid == eventUid; });
    if (it == m_events.cend()) {
        return {};
    }
    // A copy of the event: the notebook keeps it when the calendar changes or drops the event.
    CourseBook::Course c;
    c.calendarUid = it->uid;
    c.title = it->title;
    c.first = it->first;
    c.last = it->last;
    c.place = it->place;
    c.teacher = teacherOf(it->description);
    c.info = it->description;
    c.announcement = it->announcement;
    const CourseBook::Course made = m_data->book().addCourse(c, QDateTime::currentDateTimeUtc(), deviceId());
    m_data->saved(!made.uid.isEmpty(), tr("The notebook could not be made: %1"));
    return made.uid;
}

QString Courses::create(const QString &title, const QString &first, const QString &last, const QString &place,
                        const QString &teacher)
{
    if (!m_data->isOpen()) {
        return {};
    }
    CourseBook::Course c;
    c.title = title;
    c.first = QDate::fromString(first, Qt::ISODate);
    c.last = QDate::fromString(last, Qt::ISODate);
    c.place = place.trimmed();
    c.teacher = teacher.trimmed();
    const CourseBook::Course made = m_data->book().addCourse(c, QDateTime::currentDateTimeUtc(), deviceId());
    m_data->saved(!made.uid.isEmpty(), tr("The notebook could not be made: %1"));
    return made.uid;
}

bool Courses::remove(const QString &uid)
{
    if (!m_data->isOpen()) {
        return false;
    }
    const QStringList media = m_data->book().courseMedia(uid);
    const bool deleted = m_data->book().deleteCourse(uid, QDateTime::currentDateTimeUtc());
    if (!m_data->saved(deleted, tr("The notebook could not be deleted: %1"))) {
        return false;
    }
    for (const QString &name : media) {
        MediaStore::shared().remove(name);
    }

    dropCopy(uid);
    return true;
}

QVariantList Courses::entries(const QString &course) const
{
    QVariantList result;
    if (!m_data->isOpen()) {
        return result;
    }
    const QHash<QString, QStringList> tags = m_data->book().courseTags(course);
    for (const CourseBook::Entry &e : m_data->book().entries(course)) {
        result << QVariantMap{{QStringLiteral("uid"), e.uid},
                              {QStringLiteral("text"), e.text},
                              {QStringLiteral("created"), e.created.toLocalTime()},
                              {QStringLiteral("changed"), e.changed.toLocalTime()},
                              {QStringLiteral("media"), e.media},
                              {QStringLiteral("techniques"), QVariant(tags.value(e.uid)).toList()}};
    }
    return result;
}

QVariantList Courses::searchEntries(const QString &query, int limit) const
{
    QVariantList result;
    const QStringList words = searchWords(query);
    if (!m_data->isOpen() || words.isEmpty()) {
        return result;
    }
    QHash<QString, CourseBook::Course> courses;
    for (const CourseBook::Course &c : m_data->book().courses()) {
        courses.insert(c.uid, c);
    }
    for (const EntryText &e : entryTexts()) {
        if (!e.text.matches(words)) {
            continue;
        }
        const CourseBook::Course c = courses.value(e.entry.course);
        result << QVariantMap{{QStringLiteral("uid"), e.entry.uid},
                              {QStringLiteral("text"), e.entry.text},
                              {QStringLiteral("excerpt"), searchExcerpt(e.entry.text, words)},
                              {QStringLiteral("created"), e.entry.created.toLocalTime()},
                              {QStringLiteral("course"), e.entry.course},
                              {QStringLiteral("title"), c.title},
                              {QStringLiteral("first"), c.first.toString(Qt::ISODate)},
                              {QStringLiteral("last"), c.last.toString(Qt::ISODate)}};
        if (result.size() >= limit) {
            break;
        }
    }
    return result;
}

const QList<Courses::EntryText> &Courses::entryTexts() const
{
    if (m_entryTextsRevision != m_data->revision()) {
        m_entryTexts.clear();
        for (const CourseBook::Entry &e : m_data->book().allEntries()) {
            m_entryTexts.append({e, SearchText(e.text)});
        }
        m_entryTextsRevision = m_data->revision();
    }
    return m_entryTexts;
}

QList<CourseBook::Entry> Courses::allEntries() const
{
    return m_data->isOpen() ? m_data->book().allEntries() : QList<CourseBook::Entry>();
}

int Courses::entryCount() const
{
    return m_data->isOpen() ? m_data->book().entryCount() : 0;
}

std::optional<CourseBook::Entry> Courses::newestEntry() const
{
    return m_data->isOpen() ? m_data->book().newestEntry() : std::nullopt;
}

QHash<QString, QString> Courses::courseTitles() const
{
    QHash<QString, QString> titles;
    if (m_data->isOpen()) {
        for (const CourseBook::Course &c : m_data->book().courses()) {
            titles.insert(c.uid, c.title);
        }
    }
    return titles;
}

bool Courses::addEntry(const QString &course, const QString &text, const QString &media)
{
    if (!m_data->isOpen() || (text.trimmed().isEmpty() && media.isEmpty())) {
        return false;
    }
    // A page of a notebook deleted a moment ago: the entry would hang on nothing.
    if (notebook(course).isEmpty()) {
        m_data->fail(tr("The entry could not be saved: %1").arg(tr("the notebook is gone")));
        return false;
    }
    const CourseBook::Entry e = m_data->book().addEntry(course, text, QDateTime::currentDateTimeUtc(), deviceId(), media);
    return m_data->saved(!e.uid.isEmpty(), tr("The entry could not be saved: %1"));
}

bool Courses::changeEntry(const QString &uid, const QString &text)
{
    if (!m_data->isOpen() || (text.trimmed().isEmpty() && m_data->book().entryMedia(uid).isEmpty())) {
        return false;
    }
    return m_data->saved(m_data->book().changeEntry(uid, text, QDateTime::currentDateTimeUtc()),
                         tr("The entry could not be saved: %1"));
}

// The entry stays as a mark (sync), its photo or voice note goes.
bool Courses::deleteEntry(const QString &uid)
{
    if (!m_data->isOpen()) {
        return false;
    }
    const bool deleted = m_data->book().deleteEntry(uid, QDateTime::currentDateTimeUtc());
    if (!m_data->saved(deleted, tr("The entry could not be deleted: %1"))) {
        return false;
    }
    MediaStore::shared().remove(m_data->book().entryMedia(uid));
    return true;
}

bool Courses::linkTechnique(const QString &entry, const QString &technique)
{
    return m_data->isOpen()
        && m_data->saved(m_data->book().addTag(entry, technique, QDateTime::currentDateTimeUtc(), deviceId()),
                         tr("The technique could not be linked: %1"));
}

bool Courses::unlinkTechnique(const QString &entry, const QString &technique)
{
    return m_data->isOpen()
        && m_data->saved(m_data->book().removeTag(entry, technique, QDateTime::currentDateTimeUtc()),
                         tr("The link could not be removed: %1"));
}

QVariantList Courses::linkedEntries(const QString &technique) const
{
    QVariantList result;
    if (!m_data->isOpen()) {
        return result;
    }
    for (const CourseBook::Linked &l : m_data->book().linkedEntries(technique)) {
        result << QVariantMap{{QStringLiteral("uid"), l.entry.uid},
                              {QStringLiteral("text"), l.entry.text},
                              {QStringLiteral("media"), l.entry.media},
                              {QStringLiteral("created"), l.entry.created.toLocalTime()},
                              {QStringLiteral("course"), l.entry.course},
                              {QStringLiteral("title"), l.title},
                              {QStringLiteral("first"), l.first.toString(Qt::ISODate)},
                              {QStringLiteral("last"), l.last.toString(Qt::ISODate)}};
    }
    return result;
}

QList<CourseBook::Entry> Courses::namedEntries(const QString &course) const
{
    QList<CourseBook::Entry> entries = m_data->book().entries(course);
    const QHash<QString, QStringList> tags = m_data->book().courseTags(course);
    if (tags.isEmpty()) {
        return entries;
    }
    const Programme programme(m_catalog);
    for (CourseBook::Entry &e : entries) {
        for (const QString &id : tags.value(e.uid)) {
            const QString label = programme.techniqueLabel(id);
            e.techniques << (label.isEmpty() ? tr("Technique no longer in the programme") : label);
        }
    }
    return entries;
}

QString Courses::exportName(const QString &uid) const
{
    for (const CourseBook::Course &c : m_data->isOpen() ? m_data->book().courses() : QList<CourseBook::Course>()) {
        if (c.uid == uid) {
            return NotebookExport::fileName(c);
        }
    }
    return {};
}

int Courses::exportNotebook(const QString &uid, const QUrl &target)
{
    if (!m_data->isOpen()) {
        return -1;
    }
    const QList<CourseBook::Course> list = m_data->book().courses();
    const auto it = std::find_if(list.cbegin(), list.cend(), [&](const auto &c) { return c.uid == uid; });
    if (it == list.cend()) {
        return -1;
    }
    int missing = 0;
    const QString why = TargetFile::write(target, [&](QIODevice *out, QString *) {
        return NotebookExport::write(out, *it, namedEntries(uid), MediaStore::shared(), &missing);
    });
    if (!why.isEmpty()) {
        m_data->fail(tr("The notebook could not be exported: %1").arg(why));
        return -1;
    }
    m_data->clearError();
    return missing;
}

QVariantMap Courses::exportPreview(const QString &uid) const
{
    if (!m_data->isOpen()) {
        return {};
    }
    const QList<CourseBook::Course> list = m_data->book().courses();
    const auto it = std::find_if(list.cbegin(), list.cend(), [&](const auto &c) { return c.uid == uid; });
    if (it == list.cend()) {
        return {};
    }

    const NotebookExport::Summary s = NotebookExport::summary(*it, namedEntries(uid), MediaStore::shared());
    return {{QStringLiteral("title"), it->title},
            {QStringLiteral("name"), NotebookExport::fileName(*it)},
            {QStringLiteral("text"), QString::fromUtf8(s.text)},
            {QStringLiteral("photos"), s.photos},
            {QStringLiteral("voices"), s.voices},
            {QStringLiteral("missing"), s.missing},
            {QStringLiteral("bytes"), s.bytes},
            {QStringLiteral("size"), QLocale().formattedDataSize(s.bytes, 1, QLocale::DataSizeTraditionalFormat)}};
}

bool Courses::canShare() const
{
    return ShareFile::available();
}

void Courses::dropCopy(const QString &uid)
{
    QDir(copyFolder(uid)).removeRecursively();
}

// A sync or a backup may have taken a notebook away; its copy goes with it.
void Courses::dropGoneCopies()
{
    const QDir folder(ShareFile::folder());
    const QStringList copies = folder.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    if (!m_data->isOpen() || copies.isEmpty()) {
        return;
    }

    QSet<QString> kept;
    for (const CourseBook::Course &c : m_data->book().courses()) {
        kept.insert(QFileInfo(copyFolder(c.uid)).fileName());
    }
    for (const QString &copy : copies) {
        if (!kept.contains(copy)) {
            QDir(folder.filePath(copy)).removeRecursively();
        }
    }
}

QString Courses::shareCopy(const QString &uid, int *missing)
{
    const QString name = exportName(uid);
    if (name.isEmpty()) {
        return {};
    }

    QDir(ShareFile::folder()).removeRecursively();
    const QDir folder(copyFolder(uid));
    folder.mkpath(QStringLiteral("."));
    const QString path = folder.filePath(name);
    const int lost = exportNotebook(uid, QUrl::fromLocalFile(path));
    if (lost < 0) {
        return {};
    }
    if (missing) {
        *missing = lost;
    }
    return path;
}

int Courses::shareNotebook(const QString &uid)
{
    int missing = 0;
    const QString path = shareCopy(uid, &missing);
    if (path.isEmpty()) {
        return -1;
    }
    if (!ShareFile::send(path, QFileInfo(path).completeBaseName())) {
        m_data->fail(tr("The share dialog could not be opened."));
        return -1;
    }
    return missing;
}

bool Courses::addToDeviceCalendar(const QString &uid)
{
    const DeviceCalendar::Event e = deviceEvent(uid);
    return !e.title.isEmpty() && DeviceCalendar::add(e);
}

DeviceCalendar::Event Courses::deviceEvent(const QString &uid) const
{
    const QVariantMap c = notebook(uid);
    if (c.isEmpty()) {
        return {};
    }
    // The calendar event's uid, else the notebook's (a course of one's own): RFC 5545 needs one.
    const QString eventUid = c.value(QStringLiteral("calendarUid")).toString();
    return DeviceCalendar::Event{eventUid.isEmpty() ? uid : eventUid, c.value(QStringLiteral("title")).toString(),
                                QDate::fromString(c.value(QStringLiteral("first")).toString(), Qt::ISODate),
                                QDate::fromString(c.value(QStringLiteral("last")).toString(), Qt::ISODate),
                                c.value(QStringLiteral("place")).toString(), c.value(QStringLiteral("info")).toString()};
}

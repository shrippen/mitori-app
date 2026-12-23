#include "catalog.h"

#include <atomic>

#include <QCoreApplication>
#include <QEvent>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocale>

namespace {

constexpr QLatin1StringView kEnglishSuffix("_en");
constexpr QLatin1StringView kGerman("de");
constexpr QLatin1StringView kEnglish("en");

// Read by worker threads (StartBoard), written by the GUI thread on a change of language.
std::atomic<Catalog::Language> g_language{Catalog::Language::German};

int at(Catalog::Language language) { return int(language); }

// A value with every field x replaced by its x_en, in nested maps and lists too:
//   {"name": "5. Kyu", "name_en": "5th Kyu"}  →  {"name": "5th Kyu", "name_en": "5th Kyu"}
QVariant english(const QVariant &value)
{
    if (value.typeId() == QMetaType::QVariantList) {
        QVariantList list = value.toList();
        for (QVariant &item : list) {
            item = english(item);
        }
        return list;
    }
    if (value.typeId() != QMetaType::QVariantMap) {
        return value;
    }

    QVariantMap map = value.toMap();
    for (auto it = map.begin(); it != map.end(); ++it) {
        it.value() = english(it.value());
    }
    const QStringList keys = map.keys();
    for (const QString &key : keys) {
        if (key.endsWith(kEnglishSuffix)) {
            map.insert(key.chopped(kEnglishSuffix.size()), map.value(key));
        }
    }
    return map;
}

QVariantMap byId(const QVariantList &list, const QString &id)
{
    for (const QVariant &v : list) {
        const QVariantMap map = v.toMap();
        if (map.value(QStringLiteral("id")).toString() == id) {
            return map;
        }
    }
    return {};
}

} // namespace

CatalogNotifier::CatalogNotifier()
    : m_dataLanguage(Catalog::language())
{
    if (auto *app = QCoreApplication::instance()) {
        app->installEventFilter(this);
    }
}

bool CatalogNotifier::eventFilter(QObject *watched, QEvent *event)
{
    if (event->type() != QEvent::LanguageChange || watched != QCoreApplication::instance()) {
        return QObject::eventFilter(watched, event);
    }

    // First: what keeps the data's texts is current when the others read.
    if (m_dataLanguage != Catalog::language()) {
        m_dataLanguage = Catalog::language();
        emit dataLanguageChanged();
    }
    emit languageChanged();
    return QObject::eventFilter(watched, event);
}

CatalogNotifier &Catalog::notifier()
{
    static CatalogNotifier notifier;
    return notifier;
}

Catalog::Language Catalog::language()
{
    return g_language.load();
}

void Catalog::setLanguage(Language language)
{
    g_language.store(language);
}

Catalog::Language Catalog::languageOf(const QLocale &locale)
{
    // As QTranslator::load(locale, …) looks for mitori_de and mitori_en: "de-CH" finds mitori_de.
    for (const QString &name : locale.uiLanguages()) {
        if (name.startsWith(kGerman)) {
            return Language::German;
        }
        if (name.startsWith(kEnglish)) {
            return Language::English;
        }
    }
    return Language::English;
}

QVariant Catalog::inEnglish(const QVariant &value)
{
    return english(value);
}

const Catalog &Catalog::bundled()
{
    static const Catalog catalog = [] {
        Catalog c;
        c.load(QString::fromLatin1(kResource));
        return c;
    }();
    return catalog;
}

QVariantList Catalog::disciplines() const
{
    return m_disciplines[at(g_language.load())];
}

QVariantMap Catalog::discipline(const QString &id) const
{
    return byId(disciplines(), id);
}

QVariantList Catalog::grades(const QString &discipline, Grades which) const
{
    QVariantList grades = this->discipline(discipline).value(QStringLiteral("grade")).toList();
    if (which == Grades::Examinable) {
        grades.removeIf([](const QVariant &g) { return !g.toMap().value(QStringLiteral("pruefbar"), true).toBool(); });
    }
    return grades;
}

QVariantMap Catalog::grade(const QString &discipline, const QString &grade) const
{
    return byId(grades(discipline), grade);
}

QString Catalog::gradeTitle(const QString &discipline, const QString &grade) const
{
    const QString name = this->grade(discipline, grade).value(QStringLiteral("name")).toString();
    if (name.isEmpty()) {
        return {};
    }
    return shortName(discipline) + QLatin1Char(' ') + name;
}

QString Catalog::shortName(const QString &discipline) const
{
    return this->discipline(discipline).value(QStringLiteral("kurzname")).toString();
}

QVariantList Catalog::groups(const QString &discipline) const
{
    return this->discipline(discipline).value(QStringLiteral("gruppen")).toList();
}

QVariantList Catalog::techniques(const QString &discipline, const QString &grade) const
{
    QVariantList techniques = this->discipline(discipline).value(QStringLiteral("techniken")).toList();
    techniques.removeIf([&grade](const QVariant &t) { return t.toMap().value(QStringLiteral("grad")).toString() != grade; });
    return techniques;
}

// {"wartezeit": {"jahre": 1, "nach": "beginn"}}, `nach` only for a wait from the start of training.
Catalog::WaitingTime Catalog::waitingTime(const QString &discipline, const QString &grade) const
{
    const QVariantMap wait = this->grade(discipline, grade).value(QStringLiteral("wartezeit")).toMap();
    const bool fromStart = wait.value(QStringLiteral("nach")).toString() == QLatin1String("beginn");
    return {wait.value(QStringLiteral("jahre")).toInt(), fromStart ? After::TrainingStart : After::PreviousGrade};
}

QList<Catalog::Step> Catalog::steps(const QString &discipline) const
{
    QList<Step> list;
    for (const QVariant &gv : grades(discipline, Grades::Examinable)) {
        const QVariantMap g = gv.toMap();
        const QString id = g.value(QStringLiteral("id")).toString();
        list << Step{id, g.value(QStringLiteral("name")).toString(), waitingTime(discipline, id)};
    }
    return list;
}

QString Catalog::stepName(const QString &discipline, const QString &grade) const
{
    for (const Step &s : steps(discipline)) {
        if (s.id == grade) {
            return s.name;
        }
    }
    return {};
}

QString Catalog::examTitle(const QString &discipline, const QString &grade) const
{
    return stepName(discipline, grade).isEmpty() ? QString() : gradeTitle(discipline, grade);
}

// Each grade names its last form (`bis`); it starts after the last one of the grades before.
Catalog::FormRange Catalog::formRange(const QString &discipline, const QString &grade) const
{
    int previous = 0;
    for (const QVariant &g : grades(discipline)) {
        const QVariantMap map = g.toMap();
        const int upTo = map.value(QStringLiteral("bis")).toInt();
        if (map.value(QStringLiteral("id")).toString() == grade) {
            return {previous + 1, upTo};
        }
        previous = upTo > 0 ? upTo : previous;
    }
    return {};
}

QVariantList Catalog::glossary() const
{
    return m_glossary[at(g_language.load())];
}

QString Catalog::glossarySource() const
{
    return m_glossarySource[at(g_language.load())];
}

bool Catalog::load(const QString &path)
{
    for (const Language language : {Language::German, Language::English}) {
        m_disciplines[at(language)].clear();
        m_glossary[at(language)].clear();
        m_glossarySource[at(language)].clear();
    }
    m_videos.clear();
    m_dataVersion.clear();
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        return fail(QStringLiteral("%1: %2").arg(path, file.errorString()));
    }
    QJsonParseError parseError;
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &parseError);
    if (doc.isNull()) {
        return fail(QStringLiteral("%1: %2").arg(path, parseError.errorString()));
    }
    const QJsonObject root = doc.object();
    const int format = root.value(QLatin1String("format")).toInt();
    if (format != kFormat) {
        return fail(QStringLiteral("%1: format %2, expected %3").arg(path).arg(format).arg(kFormat));
    }
    const QJsonArray disciplines = root.value(QLatin1String("disziplinen")).toArray();
    if (disciplines.isEmpty()) {
        return fail(QStringLiteral("%1: no disciplines").arg(path));
    }
    const QString dataVersion = root.value(QLatin1String("stand")).toString();
    if (dataVersion.isEmpty()) {
        return fail(QStringLiteral("%1: no data version").arg(path));
    }
    m_dataVersion = dataVersion;
    m_videos = root.value(QLatin1String("videos")).toObject().toVariantMap();

    // Both languages at once: a change of language is a lookup, not a walk through the data.
    const QVariantMap glossary = root.value(QLatin1String("glossar")).toObject().toVariantMap();
    const QVariantMap glossaryEnglish = english(glossary).toMap();
    const QString words = QStringLiteral("woerter");
    const QString source = QStringLiteral("quelle");
    m_disciplines[at(Language::German)] = disciplines.toVariantList();
    m_disciplines[at(Language::English)] = english(m_disciplines[at(Language::German)]).toList();
    m_glossary[at(Language::German)] = glossary.value(words).toList();
    m_glossary[at(Language::English)] = glossaryEnglish.value(words).toList();
    m_glossarySource[at(Language::German)] = glossary.value(source).toString();
    m_glossarySource[at(Language::English)] = glossaryEnglish.value(source).toString();
    m_error.clear();
    return true;
}

bool Catalog::fail(const QString &error)
{
    m_error = error;
    return false;
}

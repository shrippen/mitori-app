#include "programme.h"

#include "bundleshelf.h"
#include "lessons.h"
#include "searchkey.h"
#include "suggestion.h"
#include "techniquemap.h"
#include "techniquename.h"

#include <QSet>
#include <QSettings>

namespace {

constexpr QLatin1StringView kShinkiToho("shinkitoho");

QVariantMap row(const QString &kind, const QString &title, const QString &jp)
{
    return {{QStringLiteral("kind"), kind}, {QStringLiteral("title"), title}, {QStringLiteral("jp"), jp}};
}

QString name(const QVariantMap &item) { return item.value(QStringLiteral("name")).toString(); }
QString kanji(const QVariantMap &item) { return item.value(QStringLiteral("kanji")).toString(); }

// The positions of a sequence (the Kamae exercise) as {title, jp}, in order; none for others.
QVariantList steps(const QVariantMap &item)
{
    QVariantList result;
    for (const QVariant &p : item.value(QStringLiteral("positionen")).toList()) {
        result << row(QStringLiteral("step"), name(p.toMap()), kanji(p.toMap()));
    }
    return result;
}

// An entry row from a technique, the kamae exercise, suburi or form of the catalog.
QVariantMap entryRow(const QVariantMap &item, const QString &title, const QString &jp)
{
    QVariantMap r = row(QStringLiteral("entry"), title, jp);
    r[QStringLiteral("id")] = item.value(QStringLiteral("id"));
    r[QStringLiteral("extra")] = item.value(QStringLiteral("zusatz"));
    r[QStringLiteral("nr")] = item.value(QStringLiteral("nr"));
    r[QStringLiteral("video")] = item.value(QStringLiteral("video"));
    r[QStringLiteral("comment")] = item.value(QStringLiteral("kommentar"));
    r[QStringLiteral("steps")] = steps(item);
    r[QStringLiteral("text")] = item.value(QStringLiteral("text"));
    r[QStringLiteral("open")] = !item.value(QStringLiteral("fragen")).toList().isEmpty();
    return r;
}

} // namespace

Programme::Programme(QObject *parent)
    : Programme(Catalog::bundled(), parent)
{
}

Programme::Programme(const Catalog &catalog, QObject *parent)
    : QObject(parent)
    , m_catalog(catalog)
    , m_language(Catalog::language())
{
    // A new language may bring the data's other one.
    connect(&Catalog::notifier(), &CatalogNotifier::languageChanged, this, [this] {
        if (m_language == Catalog::language()) {
            return;
        }
        m_language = Catalog::language();
        ++m_revision;
        emit textsChanged();
    });
    // A Lernpaket came or went: its techniques are in search(), suggest() and entry().
    connect(&Lessons::shared(), &Lessons::changed, this, [this] {
        ++m_revision;
        emit textsChanged();
    });
}

QString Programme::discipline() const
{
    const QString first = m_catalog.disciplines().value(0).toMap().value(QStringLiteral("id")).toString();
    const QString stored = QSettings().value(QStringLiteral("programme/discipline"), first).toString();
    return m_catalog.discipline(stored).isEmpty() ? first : stored;
}

void Programme::setDiscipline(const QString &discipline)
{
    if (discipline == this->discipline() || m_catalog.discipline(discipline).isEmpty()) {
        return;
    }
    QSettings().setValue(QStringLiteral("programme/discipline"), discipline);
    emit selectionChanged();
}

QVariantList Programme::grades(const QString &disciplineId) const
{
    QVariantList result;
    for (const QVariant &g : m_catalog.grades(disciplineId)) {
        QVariantMap grade = g.toMap();
        const int count = entryCount(disciplineId, grade.value(QStringLiteral("id")).toString());
        if (count == 0) {
            continue;
        }
        grade[QStringLiteral("count")] = count;
        result << grade;
    }
    return result;
}

QVariantList Programme::gradeChips(const QString &disciplineId) const
{
    QVariantList result;
    for (const QVariant &g : m_catalog.grades(disciplineId)) {
        QVariantMap grade = g.toMap();
        const int count = entryCount(disciplineId, grade.value(QStringLiteral("id")).toString());
        if (count == 0 && grade.value(QStringLiteral("inhalt")).toString().isEmpty()) {
            continue;
        }
        grade[QStringLiteral("count")] = count;
        result << grade;
    }
    return result;
}

int Programme::entryCount(const QString &disciplineId, const QString &grade) const
{
    int count = 0;
    for (const QVariant &e : gradeRows(disciplineId, grade)) {
        count += e.toMap().value(QStringLiteral("kind")) == QLatin1String("entry");
    }
    return count;
}

QVariantList Programme::practiceEntries(const QString &disciplineId, const QString &chosen) const
{
    QVariantList result;
    for (const QVariant &g : grades(disciplineId)) {
        const QVariantMap gradeMap = g.toMap();
        const QString id = gradeMap.value(QStringLiteral("id")).toString();
        for (const QVariant &e : entries(disciplineId, id)) {
            QVariantMap row = e.toMap();
            if (row.value(QStringLiteral("kind")) != QLatin1String("entry")) {
                continue;
            }
            row[QStringLiteral("current")] = id == chosen;
            result << row;
        }
        if (id == chosen) {
            break;
        }
    }
    return result;
}

QVariantList Programme::entries(const QString &disciplineId, const QString &grade) const
{
    // Every entry row names its grade (the sheet's head: "Shomen-uchi · 5. Kyu").
    // From the discipline's grade list, not grades() (that builds every grade's rows to count).
    const QString gradeName = m_catalog.grade(disciplineId, grade).value(QStringLiteral("name")).toString();
    QVariantList rows = gradeRows(disciplineId, grade);
    for (QVariant &r : rows) {
        QVariantMap row = r.toMap();
        if (row.value(QStringLiteral("kind")) != QLatin1String("entry")) {
            continue;
        }
        row[QStringLiteral("gradeName")] = gradeName;
        r = row;
    }
    return rows;
}

QVariantList Programme::gradeRows(const QString &disciplineId, const QString &grade) const
{
    if (disciplineId == kShinkiToho) {
        return shinkiTohoEntries(grade);
    }
    QHash<QString, QVariantMap> groups;
    for (const QVariant &g : m_catalog.groups(disciplineId)) {
        groups.insert(g.toMap().value(QStringLiteral("id")).toString(), g.toMap());
    }
    QVariantList result;
    QString lastGroup;
    QString lastAttack;
    for (const QVariant &t : m_catalog.techniques(disciplineId, grade)) {
        const QVariantMap technique = t.toMap();
        const QString group = technique.value(QStringLiteral("gruppe")).toString();
        if (group != lastGroup) {
            const QVariantMap g = groups.value(group);
            result << row(QStringLiteral("group"), g.value(QStringLiteral("titel")).toString(), g.value(QStringLiteral("jp")).toString());
            lastGroup = group;
            lastAttack.clear();
        }
        const QVariantMap attack = technique.value(QStringLiteral("angriff")).toMap();
        const QString attackKey = name(attack) + QLatin1Char('|') + attack.value(QStringLiteral("zusatz")).toString();
        if (!attack.isEmpty() && attackKey != lastAttack) {
            QVariantMap a = row(QStringLiteral("attack"), name(attack), attack.value(QStringLiteral("jp")).toString());
            a[QStringLiteral("extra")] = attack.value(QStringLiteral("zusatz"));
            result << a;
            lastAttack = attackKey;
        }
        QVariantMap r = entryRow(technique, name(technique), technique.value(QStringLiteral("jp")).toString());
        r[QStringLiteral("attack")] = name(attack);
        r[QStringLiteral("attackExtra")] = attack.value(QStringLiteral("zusatz"));
        r[QStringLiteral("attackJp")] = attack.value(QStringLiteral("jp"));
        if (groups.value(group).value(QStringLiteral("art")) == QLatin1String("text")) {
            r[QStringLiteral("kind")] = QStringLiteral("text");  // theory: an essay, an oral exam
        }
        result << r;
    }
    return result;
}

QVariantList Programme::shinkiTohoEntries(const QString &grade) const
{
    const QVariantMap d = m_catalog.discipline(kShinkiToho);
    const auto [from, to] = m_catalog.formRange(kShinkiToho, grade);
    const QVariantMap sections = d.value(QStringLiteral("abschnitte")).toMap();
    auto section = [&sections](const QString &key) {
        const QVariantMap s = sections.value(key).toMap();
        return row(QStringLiteral("group"), name(s), kanji(s));
    };
    QVariantList result;
    if (grade == QLatin1String("shoden")) {
        result << section(QStringLiteral("suburi"));
        for (const QVariant &s : d.value(QStringLiteral("suburi")).toList()) {
            result << entryRow(s.toMap(), name(s.toMap()), kanji(s.toMap()));
        }
        const QVariantMap kiriotoshi = d.value(QStringLiteral("kiriotoshi")).toMap();
        result << row(QStringLiteral("group"), name(kiriotoshi), kanji(kiriotoshi));
        result << entryRow(kiriotoshi, name(kiriotoshi), kanji(kiriotoshi));
        // One entry: the positions are practised and shown in one flow.
        const QVariantMap kamae = d.value(QStringLiteral("kamae")).toMap();
        result << section(QStringLiteral("kamae"));
        result << entryRow(kamae, name(kamae), kanji(kamae));
    }
    if (to == 0) {
        return result;
    }
    QVariantMap odachi = section(QStringLiteral("odachi"));
    odachi[QStringLiteral("title")] = QStringLiteral("%1 %2–%3").arg(odachi.value(QStringLiteral("title")).toString()).arg(from).arg(to);
    result << odachi;
    if (grade == QLatin1String("shoden")) {
        const QVariantMap kumidachi = d.value(QStringLiteral("kumidachi")).toMap();
        QVariantMap info = row(QStringLiteral("info"), name(kumidachi), kanji(kumidachi));
        info[QStringLiteral("id")] = kumidachi.value(QStringLiteral("id"));
        info[QStringLiteral("text")] = kumidachi.value(QStringLiteral("text"));
        info[QStringLiteral("comment")] = kumidachi.value(QStringLiteral("kommentar"));
        result << info;
    }
    for (const QVariant &o : d.value(QStringLiteral("odachi")).toList()) {
        const QVariantMap form = o.toMap();
        const int nr = form.value(QStringLiteral("nr")).toInt();
        if (nr < from || nr > to) {
            continue;
        }
        QVariantMap r = entryRow(form, name(form), kanji(form));
        r[QStringLiteral("zanshin")] = form.value(QStringLiteral("zanshin"));
        r[QStringLiteral("uchidachi")] = form.value(QStringLiteral("uchidachi"));
        r[QStringLiteral("shidachi")] = form.value(QStringLiteral("shidachi"));
        r[QStringLiteral("treffer")] = form.value(QStringLiteral("treffer"));
        r[QStringLiteral("extra")] = QStringLiteral("%1 · %2 → %3").arg(form.value(QStringLiteral("uchidachi")).toString(),
                                                                      form.value(QStringLiteral("shidachi")).toString(),
                                                                      form.value(QStringLiteral("treffer")).toString());
        result << r;
    }
    return result;
}

void Programme::eachGrade(const std::function<bool(const QString &, const QVariantMap &)> &visit) const
{
    for (const QVariant &d : m_catalog.disciplines()) {
        const QString disciplineId = d.toMap().value(QStringLiteral("id")).toString();
        for (const QVariant &g : m_catalog.grades(disciplineId)) {
            if (!visit(disciplineId, g.toMap())) {
                return;
            }
        }
    }
}

void Programme::eachTechnique(const std::function<bool(const QVariantMap &)> &visit) const
{
    QSet<QString> seen;
    bool more = true;
    eachGrade([&](const QString &disciplineId, const QVariantMap &grade) {
        QString group;
        for (const QVariant &e : entries(disciplineId, grade.value(QStringLiteral("id")).toString())) {
            QVariantMap row = e.toMap();
            if (row.value(QStringLiteral("kind")) == QLatin1String("group")) {
                group = row.value(QStringLiteral("title")).toString();
                continue;
            }
            const QString id = row.value(QStringLiteral("id")).toString();
            if (row.value(QStringLiteral("kind")) != QLatin1String("entry") || seen.contains(id)) {
                continue;
            }
            seen.insert(id);
            row[QStringLiteral("discipline")] = disciplineId;
            row[QStringLiteral("disciplineName")] = m_catalog.shortName(disciplineId);
            row[QStringLiteral("grade")] = grade.value(QStringLiteral("id"));
            row[QStringLiteral("gradeName")] = grade.value(QStringLiteral("name"));
            row[QStringLiteral("groupName")] = group;
            more = visit(row);
            if (!more) {
                break;
            }
        }
        return more;
    });
    if (!more) {
        return;
    }

    // The installed Lernpakete after the programme: rows as Lessons has them.
    const Lessons &lessons = Lessons::shared();
    for (const QVariant &p : lessons.packages()) {
        for (const QVariant &r : lessons.rows(p.toMap().value(QStringLiteral("id")).toString())) {
            if (r.toMap().value(QStringLiteral("kind")) != QLatin1String("entry")) {
                continue;
            }
            if (!visit(r.toMap())) {
                return;
            }
        }
    }
}

QVariantList Programme::search(const QString &query, int limit) const
{
    QVariantList result;
    const QStringList words = searchWords(query);
    if (words.isEmpty()) {
        return result;
    }
    for (const SearchRow &r : searchRows()) {
        if (r.text.matches(words)) {
            result << r.row;
        }
        if (result.size() >= limit) {
            break;
        }
    }
    return result;
}

namespace {

// Whether `joined` (a name without spaces and hyphens) is a run of whole words of `text`:
// "kesagake" is "kesa" "gake", not a part of "kesagakeshi".
bool containsRun(const QStringList &text, const QString &joined)
{
    for (qsizetype from = 0; from < text.size(); ++from) {
        QString run;
        for (qsizetype to = from; to < text.size() && run.size() < joined.size(); ++to) {
            run += text.at(to);
            if (run == joined) {
                return true;
            }
            if (!joined.startsWith(run)) {
                break;
            }
        }
    }
    return false;
}

QStringList wordsOf(const QString &text)
{
    return searchKey(text).split(u' ', Qt::SkipEmptyParts);
}

} // namespace

QVariantList Programme::techniquesNamed(const QString &word, int limit) const
{
    QVariantList result;
    const QString joined = searchKey(word).remove(u' ');
    if (joined.isEmpty()) {
        return result;
    }
    for (const SearchRow &r : searchRows()) {
        if (result.size() >= limit) {
            break;
        }
        if (containsRun(r.titleWords, joined) || containsRun(r.attackWords, joined)) {
            result << r.row;
        }
    }
    return result;
}

QVariantList Programme::searchComments(const QString &query, int limit) const
{
    QVariantList result;
    const QStringList words = searchWords(query);
    if (words.isEmpty()) {
        return result;
    }
    for (const SearchRow &r : searchRows()) {
        if (!r.comment || !r.comment->matches(words)) {
            continue;
        }
        QVariantMap row = r.row;
        row[QStringLiteral("excerpt")] = searchExcerpt(r.row.value(QStringLiteral("comment")).toMap().value(QStringLiteral("text")).toString(), words);
        result << row;
        if (result.size() >= limit) {
            break;
        }
    }
    return result;
}

const QList<Programme::SearchRow> &Programme::searchRows() const
{
    // The language checked here, as in entry(); also the Lernpakete.
    if (m_searchLanguage != Catalog::language() || m_searchLessons != Lessons::shared().revision()) {
        m_searchRows.clear();
        m_searchLanguage = Catalog::language();
        m_searchLessons = Lessons::shared().revision();
    }
    if (!m_searchRows.isEmpty()) {
        return m_searchRows;
    }
    eachTechnique([this](const QVariantMap &row) {
        const QStringList fields{row.value(QStringLiteral("title")).toString(),
                                 row.value(QStringLiteral("jp")).toString(),
                                 row.value(QStringLiteral("extra")).toString(),
                                 row.value(QStringLiteral("attack")).toString(),
                                 row.value(QStringLiteral("attackExtra")).toString(),
                                 row.value(QStringLiteral("attackJp")).toString(),
                                 row.value(QStringLiteral("groupName")).toString()};
        // The Kamae exercise is found by its positions too (Seigan, Hongaku …).
        QStringList stepFields;
        for (const QVariant &step : row.value(QStringLiteral("steps")).toList()) {
            stepFields << step.toMap().value(QStringLiteral("title")).toString() << step.toMap().value(QStringLiteral("jp")).toString();
        }
        std::optional<SearchText> comment;
        const QVariantMap c = row.value(QStringLiteral("comment")).toMap();
        if (!c.isEmpty()) {
            comment.emplace(c.value(QStringLiteral("titel")).toString() + u' ' + c.value(QStringLiteral("text")).toString());
        }
        m_searchRows.append({row, SearchText((fields + stepFields).join(u' ')), comment,
                             wordsOf(row.value(QStringLiteral("title")).toString()),
                             wordsOf(row.value(QStringLiteral("attack")).toString())});
        return true;
    });
    return m_searchRows;
}

QVariantList Programme::suggest(const QString &text, int limit, const QStringList &without) const
{
    QVariantList rows;
    eachTechnique([&rows](const QVariantMap &row) {
        rows << row;
        return true;
    });
    return suggestTechniques(rows, text, discipline(), limit, without);
}

QString Programme::techniqueLabel(const QString &id) const
{
    const QVariantMap e = entry(id);
    const QString title = e.value(QStringLiteral("title")).toString();
    if (title.isEmpty()) {
        return {};
    }
    QStringList parts = techniqueParts(e);
    parts << (e.value(QStringLiteral("disciplineName")).toString() + u' ' + e.value(QStringLiteral("gradeName")).toString()).trimmed();
    parts.removeAll(QString());
    return parts.join(QStringLiteral(" · "));
}

QString Programme::labelOrGone(const QString &id) const
{
    const QString label = techniqueLabel(id);
    return label.isEmpty() ? goneTitle(id) : label;
}

QVariantMap Programme::entryOrGone(const QString &id) const
{
    const QVariantMap found = entry(id);
    if (!found.isEmpty()) {
        return found;
    }
    return {{QStringLiteral("id"), id},
            {QStringLiteral("title"), goneTitle(id)},
            {QStringLiteral("disciplineName"), QString()},
            {QStringLiteral("gradeName"), QString()}};
}

QString Programme::goneTitle(const QString &id)
{
    // "lern/shirakawa-1/…" of a package whose content this device never had (a note that came
    // by sync); a removed package keeps its content.
    if (id.startsWith(QLatin1String(Lessons::kPrefix)) && BundleShelf::shared().content(id.section(u'/', 1, 1)).isEmpty()) {
        return tr("Package not on this device");
    }
    return tr("Technique no longer in the programme");
}

QVariantMap Programme::entry(const QString &id) const
{
    if (id.startsWith(QLatin1String(Lessons::kPrefix))) {
        return Lessons::shared().entry(id);
    }

    // Built once per language: the search page asks for one entry per note found. The language is
    // checked here, not by the notifier: other services may ask before this one heard of it.
    if (m_indexLanguage != Catalog::language()) {
        m_entryIndex.clear();
        m_indexLanguage = Catalog::language();
    }
    if (m_entryIndex.isEmpty()) {
        eachGrade([this](const QString &disciplineId, const QVariantMap &grade) {
            const QString gradeId = grade.value(QStringLiteral("id")).toString();
            for (const QVariant &e : entries(disciplineId, gradeId)) {
                QVariantMap found = e.toMap();
                const QString entryId = found.value(QStringLiteral("id")).toString();
                if (entryId.isEmpty() || m_entryIndex.contains(entryId)) {
                    continue;
                }
                found[QStringLiteral("discipline")] = disciplineId;
                found[QStringLiteral("disciplineName")] = m_catalog.shortName(disciplineId);
                found[QStringLiteral("grade")] = gradeId;
                m_entryIndex.insert(entryId, found);
            }
            return true;
        });
    }
    return m_entryIndex.value(id);
}

QVariantList Programme::techniqueMap(const QString &disciplineId, const QString &grade) const
{
    QList<TechniqueMap::Grade> covered;
    for (const QVariant &g : grades(disciplineId)) {
        const QVariantMap gradeMap = g.toMap();
        const QString gradeId = gradeMap.value(QStringLiteral("id")).toString();
        covered << TechniqueMap::Grade{gradeMap.value(QStringLiteral("name")).toString(), entries(disciplineId, gradeId)};
        if (gradeId == grade) {
            break;
        }
    }
    if (disciplineId == kShinkiToho) {
        return TechniqueMap::forms(covered, m_catalog.discipline(disciplineId));
    }
    return TechniqueMap::matrices(covered, m_catalog.groups(disciplineId));
}

#pragma once

#include <QStringList>
#include <QVariantMap>

// "Katate-dori (Ai-hanmi)", as technique.js writes it on the pages.
inline QString withExtra(const QString &name, const QString &extra)
{
    return extra.isEmpty() || name.isEmpty() ? name : QStringLiteral("%1 (%2)").arg(name, extra);
}

// Number, name, addition and attack of an entry, empty ones too. One with a number has its
// addition apart, as in the lists: "5", "Gohon-me", "Migi", "".
inline QStringList techniqueParts(const QVariantMap &entry)
{
    const auto text = [&entry](const QString &key) { return entry.value(key).toString(); };
    const int nr = entry.value(QStringLiteral("nr")).toInt();
    const QString title = text(QStringLiteral("title"));
    const QString extra = text(QStringLiteral("extra"));
    return {nr > 0 ? QString::number(nr) : QString(),
            nr > 0 ? title : withExtra(title, extra),
            nr > 0 ? extra : QString(),
            withExtra(text(QStringLiteral("attack")), text(QStringLiteral("attackExtra")))};
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import Mitori
import "coursedays.js" as CourseDays
import "technique.js" as Technique

// Glossary and search (clickdummy "Glossar & Suche"). Without a query: the glossary A–Z (word,
// kanji, translation in the app's language, a speaker button). With a query: techniques of every
// discipline and grade by name, attack (with its addition), group or Japanese, the glossary (also
// by the translation's words), the own notes, the Shinki Toho comments and the course notebooks'
// entries; the glossary first, as the techniques can be up to 50 rows. Case, accents, hyphens and
// okurigana do not matter; several words must all match. A technique opens its sheet, a note its
// notes page, a comment hit the comment, an entry its notebook (scrolled to the entry).
//
// Each kind of hit is one description (`kinds`); everything below walks them, so a new kind is a new
// description there.
//
//   kinds ── browse / find ──► found.hits ── heading, hint ──► rows ── text, subtitle, open … ──► the list
//
// Wide window (a tablet sideways): letter rail | list | detail of the word tapped. A phone: the list
// with a slim rail at its right edge; dragging over it jumps, a bubble shows the letter.
//
//   [A-Z rail] [ListView (virtual: about 300 words, or up to 50 rows of each other kind found)] [detail]
//                ├─ header   hints
//                ├─ rows     the glossary under pinned A … Z headings without a query; with one the
//                │           words, techniques, notes, comments and course notes found, each kind
//                │           under its heading and with a hint when there are more
//                └─ footer   source of the translations
Kirigami.Page {
    id: page

    padding: 0
    // The on-screen keyboard shrinks the window: the columns stay while a field is typed in.
    readonly property TypingHold hold: TypingHold { target: page }
    readonly property bool wide: hold.wide
    // The word the detail shows (wide): the one tapped, else the first found.
    property var chosen: null
    readonly property var detailWord: chosen || (glossary.length > 0 ? glossary[0] : null)
    readonly property var alphabet: "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")
    // The letters with a word (the glossary without a query).
    readonly property var usedLetters: searching ? [] : Array.from(new Set(glossary.map(w => w.letter)))
    readonly property real railWidth: Look.unit(28)

    // A page keeps the platform's colours (Theme.inherit: false): give it the style's, and
    // the style's page ground (Look: Kante or Shinki).
    property Item lookScope: LookScope { target: page }
    background: Rectangle { color: Look.backgroundColor }

    // The query searched (follows the field after a short pause while typing).
    property string query: ""
    readonly property bool searching: query.trim() !== ""
    // At most `limit` hits of a kind are listed (the glossary: all); one more found says there are more.
    readonly property int limit: 50
    // The kinds of hit, in the list's order:
    //   kind               its rows' kind; rowName: their objectName
    //   heading(data, searching)  the heading a hit stands under
    //   browse()           the hits without a query (only the glossary has some)
    //   find(query, max)   the hits of a query, `max` one more than the list shows
    //   hintName, hint(limit)     the hint when there are more; without them every hit is listed
    //   text, subtitle, leading, meta (data)   what a row says; leading and meta where it has them
    //   open(data)         what a tap does
    // The texts are functions: `rows` then follows a new language at once, not once for each of them.
    readonly property var kinds: [
        {
            kind: "word",
            rowName: "glossaryRow",
            // A–Z headings in the whole glossary.
            heading: (word, searching) => searching ? qsTr("Glossary") : word.letter,
            browse: () => Glossary.words,
            find: query => Glossary.search(query),
            text: word => word.word,
            subtitle: word => word.meaning || qsTr("No translation in the lexicon"),
            // Wide: shown in the detail; else said.
            open: word => {
                if (page.wide) {
                    page.chosen = word
                    return
                }
                Glossary.say(word.speech)
            }
        },
        {
            kind: "technique",
            rowName: "techniqueResult",
            heading: () => qsTr("Techniques"),
            find: (query, max) => Programme.search(query, max),
            hintName: "moreHint",
            hint: limit => qsTr("More than %1 techniques found. Add a word to narrow the search.").arg(limit),
            // As in the programme: the technique's and the attack's addition tell rows apart.
            text: found => Technique.name(found) + (found.jp ? "  " + found.jp : ""),
            subtitle: found => [found.disciplineName + " " + found.gradeName, found.groupName,
                                Technique.attack(found), Technique.addition(found)].filter(x => x).join(" · "),
            leading: found => found.nr ? String(found.nr) : "",
            open: found => sheet.show(found)
        },
        {
            kind: "note",
            rowName: "noteResult",
            heading: () => qsTr("Notes"),
            // The revision is read so that the hits follow a note written meanwhile.
            find: (query, max) => Practice.notesRevision < 0 ? [] : Practice.searchNotes(query, max),
            hintName: "notesMoreHint",
            hint: limit => qsTr("More than %1 notes found. Add a word to narrow the search.").arg(limit),
            // The part around the word.
            text: note => note.excerpt,
            subtitle: note => {
                // Appearance.language is read so that the binding follows a new language, which
                // entryOrGone() alone would not; it changes once every catalog is in place.
                const technique = Appearance.language >= 0 ? Programme.entryOrGone(note.entry) : ({})
                return [Technique.name(technique), Technique.attack(technique), Technique.addition(technique),
                        note.created.toLocaleDateString(Qt.locale(), Locale.ShortFormat)].filter(x => x).join(" · ")
            },
            // Its technique's notes.
            open: note => page.Kirigami.PageStack.push(Qt.resolvedUrl("NotesPage.qml"), { entry: Programme.entryOrGone(note.entry) })
        },
        {
            kind: "comment",
            rowName: "commentResult",
            heading: () => qsTr("In comments"),
            find: (query, max) => Programme.searchComments(query, max),
            hintName: "commentsMoreHint",
            hint: limit => qsTr("More than %1 comments found. Add a word to narrow the search.").arg(limit),
            text: found => Technique.name(found),
            subtitle: found => [Technique.addition(found), found.excerpt].filter(x => x).join(" · "),
            meta: found => found.gradeName,
            open: found => page.Kirigami.PageStack.push(Qt.resolvedUrl("CommentPage.qml"), { entry: found })
        },
        {
            kind: "courseEntry",
            rowName: "courseEntryResult",
            heading: () => qsTr("In course notes"),
            find: (query, max) => Courses.revision < 0 ? [] : Courses.searchEntries(query, max),
            hintName: "courseEntriesMoreHint",
            hint: limit => qsTr("More than %1 course notes found. Add a word to narrow the search.").arg(limit),
            text: entry => entry.excerpt,
            subtitle: entry => [entry.title, CourseDays.range(entry.first, entry.last)].filter(x => x).join(" · "),
            // Its notebook, scrolled to the entry.
            open: entry => page.Kirigami.PageStack.push(Qt.resolvedUrl("CoursePage.qml"), { uid: entry.course, entryUid: entry.uid })
        }
    ]
    // What the query finds, all at once: the rows below follow once for a new query, not once for
    // each kind found (a new list for the list view each time, made anew).
    readonly property var found: {
        const query = page.query
        const searching = query.trim() !== ""
        const hits = {}
        for (const kind of page.kinds) {
            if (!searching) {
                hits[kind.kind] = kind.browse ? kind.browse() : []
                continue
            }
            // One more than the list shows says there are more.
            hits[kind.kind] = kind.find(query, page.limit + 1)
        }
        return { searching: searching, hits: hits }
    }
    // The glossary rows: every word, or the words found.
    readonly property var glossary: found.hits.word
    readonly property bool canSpeak: Glossary.speech === Glossary.Ready
    // The list's rows: {kind: a kind's or "hint", section, data}. The words come first, row i is
    // glossary[i]. One virtual list: only the rows on screen are made, not every technique and note
    // found (100 rows, 0.1 s on the first letter).
    readonly property var rows: {
        const found = page.found
        const rows = []
        for (const kind of page.kinds) {
            const hits = found.hits[kind.kind]
            const cut = !!kind.hintName && hits.length > page.limit
            for (const data of cut ? hits.slice(0, page.limit) : hits) {
                rows.push({ kind: kind.kind, section: kind.heading(data, found.searching), data: data })
            }
            if (cut) {
                rows.push({ kind: "hint", section: kind.heading(hits[0], found.searching),
                            data: { name: kind.hintName, text: kind.hint(page.limit) } })
            }
        }
        return rows
    }

    title: qsTr("Glossary & search")

    // A new query shows its results from the top (the list keeps its position when the header
    // with the techniques found changes height, which left it above the first row).
    onQueryChanged: {
        chosen = null
        Qt.callLater(list.positionViewAtBeginning)
    }

    // A tap on a letter: its section at the top.
    function jumpTo(letter) {
        list.positionViewAtIndex(page.glossary.findIndex(w => w.letter === letter), ListView.Beginning)
    }

    header: LookToolBar {
        LookTextField {
            id: field

            objectName: "searchField"
            anchors.fill: parent
            placeholderText: qsTr("Kiriotoshi, 切り落とし or Hüftwurf")
            Accessible.name: qsTr("Search")
            onTextChanged: pause.restart()
            onAccepted: page.query = text
            // Down goes into the list.
            Keys.onDownPressed: {
                list.currentIndex = Math.max(0, list.currentIndex)
                list.forceActiveFocus()
            }
        }
    }

    // A short pause: a search takes some 20 ms, a letter typed fast comes after about 100.
    Timer {
        id: pause

        interval: 100
        onTriggered: page.query = field.text
    }

    // Once the page has slid in: the field has the focus, and what the search compares is built now,
    // not on the first letter.
    Timer {
        running: true
        interval: Kirigami.Units.longDuration
        onTriggered: {
            // The field takes the focus once the page has its size: TypingHold keeps the columns and
            // the height of the moment typing starts.
            // Not once the reader has typed or gone into the list.
            if (field.text === "" && !list.activeFocus) {
                field.forceActiveFocus()
            }
            Programme.prepareSearch()
            Practice.prepareSearch()
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Wide: the rail stays in place at the left while the list scrolls.
        LetterRail {
            objectName: "letterRail"
            Layout.fillHeight: true
            Layout.preferredWidth: page.railWidth
            Layout.topMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            visible: page.wide && !page.searching
            letters: page.alphabet
            available: page.usedLetters
            current: list.currentSection
            onPicked: letter => page.jumpTo(letter)
        }

    ListView {
        id: list

        objectName: "glossaryList"
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        model: page.rows
        reuseItems: true
        QQC2.ScrollBar.vertical: QQC2.ScrollBar {
            id: bar

            objectName: "glossaryBar"
        }
        // Without the three parts (a phone, a desktop window, a broad tablet upright) the rows keep
        // the reading width (Tablet.pageWidth) in the middle, each at `sideGap`.
        readonly property real sideGap: page.wide ? 0 : Tablet.sidePadding(width, 0)
        // At the right the rows leave the scroll bar free, so it crosses no kanji.
        readonly property real endGap: Math.max(sideGap, bar.visible ? bar.width : 0)
        readonly property real rowWidth: width - sideGap - endGap
        // The list stays at its top while the head changes height (a query's results, the speech
        // hint, letters wrapping anew), only if it stood there: not once the reader has moved it
        // (flick, wheel, keys, a letter). A head that changes height leaves contentY as it is.
        property bool keepTop: true
        onContentYChanged: keepTop = atYBeginning

        function toTop() {
            if (keepTop) {
                positionViewAtBeginning()
            }
        }
        currentIndex: -1
        activeFocusOnTab: true
        // A–Z headings in the whole glossary; with a query each kind stands under its own.
        section.property: "section"
        // The heading stays at the top while its section scrolls, on the page's ground.
        section.labelPositioning: ViewSection.InlineLabels | ViewSection.CurrentLabelAtStart
        section.delegate: Rectangle {
            required property string section

            width: list.width
            height: heading.implicitHeight
            color: Look.backgroundColor

            LookSectionLabel {
                id: heading

                objectName: "letterHeading"
                x: list.sideGap
                width: list.rowWidth
                topPadding: Kirigami.Units.largeSpacing
                bottomPadding: Kirigami.Units.smallSpacing
                leftPadding: Kirigami.Units.largeSpacing
                text: parent.section
            }
        }

        // Up from the first row goes back to the field; Return or Space say the current word or open
        // the current technique or note.
        Keys.onUpPressed: event => {
            if (currentIndex > 0) {
                event.accepted = false
                return
            }
            field.forceActiveFocus()
        }
        Keys.onReturnPressed: page.openRow(page.rows[list.currentIndex])
        Keys.onEnterPressed: page.openRow(page.rows[list.currentIndex])
        Keys.onSpacePressed: page.openRow(page.rows[list.currentIndex])

        // The hints; rows and headings bring their own margin.
        header: ColumnLayout {
            x: list.sideGap
            width: list.rowWidth
            spacing: Kirigami.Units.smallSpacing
            onHeightChanged: Qt.callLater(list.toTop)

            LookLabel {
                objectName: "glossaryIntro"
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.largeSpacing
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                visible: !page.searching
                text: qsTr("%n Japanese term(s), with kanji and translation.", "", Glossary.words.length)
                color: Look.mutedTextColor
                wrapMode: Text.Wrap
            }

            LookLabel {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                objectName: "speechHint"
                // Once with the glossary, not above every result.
                visible: !page.searching && (Glossary.speech === Glossary.NoVoice || Glossary.speech === Glossary.Unsupported)
                text: Glossary.speech === Glossary.Unsupported
                      ? qsTr("No speech output in this version: no pronunciation.")
                      : qsTr("No Japanese voice found: no pronunciation (Android: settings, text-to-speech).")
                color: Look.mutedTextColor
                wrapMode: Text.Wrap
            }

            LookLabel {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                visible: page.searching && page.rows.length === 0
                text: qsTr("Nothing found for “%1”.").arg(page.query.trim())
                color: Look.mutedTextColor
                wrapMode: Text.Wrap
            }
        }

        delegate: Loader {
            id: rowLoader

            required property var modelData
            required property int index

            // Full width, so that the view's own placing of its items does not matter: the row
            // inside keeps the reading width.
            width: ListView.view.width
            sourceComponent: modelData.kind === "hint" ? hintRow : resultRow

            Component {
                id: resultRow

                LookListRow {
                    id: row

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: list.sideGap
                    anchors.rightMargin: list.endGap
                    readonly property var found: rowLoader.modelData.data
                    readonly property string kind: rowLoader.modelData.kind

                    objectName: page.kindOf(rowLoader.modelData.kind)?.rowName || ""
                    // The list is one Tab stop; Up and Down move in it.
                    activeFocusOnTab: false
                    focusOnClick: false
                    // Kind and data together from the row itself, in every binding that reads data:
                    // `kind` and `found` are two bindings, and a reused row may have the new kind with
                    // the old data.
                    selected: (rowLoader.ListView.isCurrentItem && list.activeFocus)
                              || (page.wide && rowLoader.modelData.kind === "word" && !!page.detailWord
                                  && rowLoader.modelData.data.word === page.detailWord.word)
                    leadingText: page.partOf(rowLoader.modelData, "leading")
                    meta: page.partOf(rowLoader.modelData, "meta")
                    text: page.rowText(rowLoader.modelData)
                    subtitle: page.rowSubtitle(rowLoader.modelData)
                    // A tap, or Return and Space on the current row (the list's keys), says the word
                    // or opens what was found.
                    onClicked: {
                        list.currentIndex = rowLoader.index
                        page.openRow(rowLoader.modelData)
                    }
                    // The kanji at the right end, as large as the word (the row's meta figure is small);
                    // the button in a Loader: an invisible one would still keep its room.
                    trailing: Item {
                        // Sized by hand: the row hides a slot whose children have no size yet.
                        implicitWidth: kanji.width + (voice.active ? voice.width + Kirigami.Units.smallSpacing : 0)
                        implicitHeight: Math.max(kanji.height, voice.height)

                        LookLabel {
                            id: kanji

                            objectName: "rowKanji"
                            anchors.verticalCenter: parent.verticalCenter
                            text: rowLoader.modelData.kind === "word" ? rowLoader.modelData.data.jp : ""
                            font: Look.japaneseFont(Look.titleFont(Look.defaultFont.pointSize * 1.25))
                            color: Look.mutedTextColor
                        }

                        Loader {
                            id: voice

                            x: kanji.width + Kirigami.Units.smallSpacing
                            anchors.verticalCenter: parent.verticalCenter
                            active: page.canSpeak && row.kind === "word"
                            sourceComponent: LookToolButton {
                                objectName: "sayButton"
                                focusPolicy: Qt.NoFocus
                                display: QQC2.AbstractButton.IconOnly
                                icon.name: "media-playback-start"
                                text: qsTr("Pronunciation")
                                Accessible.name: qsTr("Pronounce %1").arg(rowLoader.modelData.data.word || "")
                                onClicked: Glossary.say(row.found.speech)
                            }
                        }
                    }
                }
            }

            Component {
                id: hintRow

                LookLabel {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: list.sideGap
                    anchors.rightMargin: list.endGap
                    objectName: rowLoader.modelData.data.name
                    leftPadding: Kirigami.Units.largeSpacing
                    rightPadding: Kirigami.Units.largeSpacing
                    topPadding: Kirigami.Units.smallSpacing
                    bottomPadding: Kirigami.Units.smallSpacing
                    text: rowLoader.modelData.data.text
                    color: Look.mutedTextColor
                    wrapMode: Text.Wrap
                }
            }
        }

        footer: ColumnLayout {
            x: list.sideGap
            width: list.rowWidth
            spacing: Kirigami.Units.largeSpacing

            LookLabel {
                objectName: "glossarySource"
                Layout.fillWidth: true
                Layout.margins: Kirigami.Units.largeSpacing
                visible: page.glossary.length > 0
                text: qsTr("Translations: %1").arg(Glossary.source)
                font: Look.smallFont
                color: Look.mutedTextColor
                wrapMode: Text.Wrap
            }
        }
    }


        // Phone: a slim rail at the right edge; dragging over it jumps, a bubble shows the letter.
        LetterRail {
            objectName: "letterRailPhone"
            Layout.fillHeight: true
            Layout.preferredWidth: page.railWidth
            Layout.topMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            visible: !page.wide && !page.searching
            bubble: true
            letters: page.alphabet
            available: page.usedLetters
            current: list.currentSection
            onPicked: letter => page.jumpTo(letter)
        }

        // Wide: the word tapped.
        Rectangle {
            objectName: "glossaryDetail"
            visible: page.wide
            Layout.fillHeight: true
            Layout.preferredWidth: Math.round(page.width * 0.4)
            color: Look.cardColor

            Rectangle {
                width: Look.borderWidth
                height: parent.height
                color: Look.ruleColor
            }

            QQC2.ScrollView {
                id: detailScroll

                anchors.fill: parent
                anchors.margins: Kirigami.Units.largeSpacing * 2
                contentWidth: availableWidth

                WordDetail {
                    width: detailScroll.availableWidth
                    word: page.detailWord
                    onTechniqueRequested: technique => page.openRow({ kind: "technique", data: technique })
                }
            }
        }
    }

    function kindOf(name) {
        return page.kinds.find(k => k.kind === name)
    }

    // What a row says as `part`; "" where its kind says nothing there, and for a hint.
    function partOf(row, part) {
        const kind = page.kindOf(row.kind)
        return kind && kind[part] ? kind[part](row.data) : ""
    }

    function rowText(row) {
        return page.partOf(row, "text")
    }

    function rowSubtitle(row) {
        return page.partOf(row, "subtitle")
    }

    function openRow(row) {
        if (!row) {
            return
        }
        page.kindOf(row.kind)?.open(row.data)
    }

    TechniqueSheet {
        id: sheet

        objectName: "techniqueSheet"
        host: page
    }
}

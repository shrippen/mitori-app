import QtQuick
import QtTest
import Mitori

// The hits of the search (SearchPage): what each kind of hit says, its heading and its hint; the addition
// of its technique tells two of one name apart.
TestCase {
    name: "SearchRows"
    when: windowShown
    visible: true

    property var page: null

    function initTestCase() {
        const made = Qt.createComponent("qrc:/qt/qml/Mitori/qml/SearchPage.qml")
        verify(made.status === Component.Ready, made.errorString())
        page = made.createObject(this)
    }
    function cleanupTestCase() {
        page.destroy()
    }

    function test_comment() {
        // Only techniques with a number have comments: the addition stands before what was found.
        const form = { title: "Ippon-me · Hitotsu-gachi", extra: "In · Seigan", nr: 1, excerpt: "…" }
        compare(page.rowText({ kind: "comment", data: form }), "Ippon-me · Hitotsu-gachi")
        compare(page.rowSubtitle({ kind: "comment", data: form }), "In · Seigan · …")
    }

    function noteLine(technique) {
        return page.rowSubtitle({ kind: "note", data: { entry: technique.id, created: new Date(2026, 10, 1) } })
    }
    function techniques(discipline) {
        const grades = Programme.disciplines.find(d => d.id === discipline).grade
        return grades.reduce((rows, g) => rows.concat(Programme.entries(discipline, g.id)), []).filter(r => r.kind === "entry")
    }

    // Nine techniques of 5th Kyu are an "Ikkyo": a note's hit names the attack too.
    function test_note() {
        const all = techniques("aikido")
        const varied = all.find(r => r.extra && !r.nr && r.attackExtra)
        verify(varied !== undefined, "a technique with an addition and an attack with one")
        verify(noteLine(varied).startsWith(varied.title + " (" + varied.extra + ") · " + varied.attack + " (" + varied.attackExtra + ") · "), noteLine(varied))

        const form = techniques("shinkitoho").find(r => r.nr && r.extra)
        verify(form !== undefined, "a form with a number and an addition")
        verify(noteLine(form).startsWith(form.title + " · " + form.extra + " · "), noteLine(form))
    }

    // Every kind of hit, in the list's order. Opening one is in tst_ui.qml (test_9_search*, test_9b_*).
    readonly property var headings: ({ word: "Glossary", technique: "Techniques", note: "Notes",
                                       comment: "In comments", courseEntry: "In course notes" })
    readonly property var rowNames: ({ word: "glossaryRow", technique: "techniqueResult", note: "noteResult",
                                       comment: "commentResult", courseEntry: "courseEntryResult" })
    readonly property var hints: [
        { kind: "technique", name: "moreHint", text: "More than 50 techniques found. Add a word to narrow the search." },
        { kind: "note", name: "notesMoreHint", text: "More than 50 notes found. Add a word to narrow the search." },
        { kind: "courseEntry", name: "courseEntriesMoreHint",
          text: "More than 50 course notes found. Add a word to narrow the search." }]

    // The notes and the notebook a case added.
    property var noted: []
    property string course: ""

    function cleanup() {
        for (const entry of noted) {
            Practice.notes(entry).filter(n => n.text.startsWith("zq")).forEach(n => Practice.deleteNote(n.uid))
        }
        noted = []
        if (course !== "") {
            Courses.remove(course)
            course = ""
        }
        page.query = ""
    }

    function addNote(entry, text) {
        verify(Practice.addNote(entry, text))
        noted = noted.concat([entry])
    }
    function addCourse() {
        course = Courses.create("Winterlehrgang", "2026-01-10", "2026-01-11", "", "")
        verify(course !== "")
    }

    function show(query) {
        page.width = 400
        page.height = 800
        page.query = query
    }
    function rowsOf(kind) {
        return page.rows.filter(r => r.kind === kind)
    }
    // The item of row i, scrolled into view.
    function itemOf(i, name) {
        const list = findChild(page, "glossaryList")
        list.positionViewAtIndex(i, ListView.Contain)
        tryVerify(() => !!list.itemAtIndex(i) && findChild(list.itemAtIndex(i), name) !== null, 2000, name + " at " + i)
        return findChild(list.itemAtIndex(i), name)
    }
    // The first row of a kind: its heading, objectName, text and subtitle.
    function shows(kind) {
        const i = page.rows.findIndex(r => r.kind === kind)
        verify(i >= 0, kind + " found")
        compare(page.rows[i].section, headings[kind])
        const item = itemOf(i, rowNames[kind])
        compare(item.text, page.rowText(page.rows[i]))
        compare(item.subtitle, page.rowSubtitle(page.rows[i]))
        return item
    }

    function test_word() {
        show("koshi-nage")
        const item = shows("word")
        compare(item.text, item.found.word)
        compare(item.subtitle, item.found.meaning)
        compare(item.leadingText, "")
        compare(item.meta, "")
        show("")
        compare(page.rows[0].section, page.rows[0].data.letter)
    }

    function test_technique() {
        show("odachi")
        const item = shows("technique")
        const t = item.found
        verify(t.nr, "a form with a number")
        verify(item.text.startsWith(t.title) && item.text.endsWith(t.jp), item.text)
        verify(item.subtitle.startsWith(t.disciplineName + " " + t.gradeName + " · " + t.groupName), item.subtitle)
        compare(item.leadingText, String(t.nr))
        compare(item.meta, "")
    }

    function test_note_row() {
        const form = techniques("shinkitoho").find(r => r.nr && r.extra)
        addNote(form.id, "zqx merken")
        show("zqx")
        const item = shows("note")
        compare(item.text, "zqx merken")
        verify(item.subtitle.startsWith(form.title + " · " + form.extra + " · "), item.subtitle)
        compare(item.leadingText, "")
        compare(item.meta, "")
    }

    function test_comment_row() {
        show("hochst angespannte")
        const item = shows("comment")
        verify(item.text.startsWith(item.found.title), item.text)
        verify(item.subtitle.endsWith(item.found.excerpt), item.subtitle)
        compare(item.leadingText, "")
        compare(item.meta, item.found.gradeName)
    }

    function test_course_entry() {
        addCourse()
        verify(Courses.addEntry(course, "zqx Hüftdrehung"))
        show("zqx")
        const item = shows("courseEntry")
        compare(item.text, "zqx Hüftdrehung")
        verify(item.subtitle.startsWith("Winterlehrgang · "), item.subtitle)
        compare(item.leadingText, "")
        compare(item.meta, "")
    }

    // Notes and course notes written while their hits show.
    function test_follows_changes() {
        show("zqx")
        compare(page.rows.length, 0)
        addNote("searchrows", "zqx neu")
        tryVerify(() => rowsOf("note").length === 1)
        addCourse()
        verify(Courses.addEntry(course, "zqx auch"))
        tryVerify(() => rowsOf("courseEntry").length === 1)
    }

    function textItem(item, text) {
        if (item.text === text) {
            return item
        }
        for (const child of item.children) {
            const found = textItem(child, text)
            if (found !== null) {
                return found
            }
        }
        return null
    }

    function test_nothing_found() {
        show("qqqzzz")
        compare(page.rows.length, 0)
        const list = findChild(page, "glossaryList")
        const nothing = textItem(list.headerItem, "Nothing found for “qqqzzz”.")
        verify(nothing !== null && nothing.visible)
        // One hit of any kind, and it goes.
        addNote("searchrows", "zqx da")
        show("zqx")
        verify(!nothing.visible)
    }

    // More than the limit: each kind cut, with its hint, the kinds in their order. Not the comments: the
    // programme has only 48, so no query reaches their hint.
    function test_hints() {
        addCourse()
        for (let i = 0; i <= page.limit; i++) {
            addNote("searchrows", "zqy e " + i)
            verify(Courses.addEntry(course, "zqy e " + i))
        }
        show("zqy")
        compare(rowsOf("note").length, page.limit)
        compare(rowsOf("hint").map(r => r.data.name).join(), "notesMoreHint,courseEntriesMoreHint")
        // As many as the limit: no hint.
        Practice.deleteNote(Practice.notes("searchrows").find(n => n.text === "zqy e 0").uid)
        tryVerify(() => rowsOf("hint").length === 1)
        compare(rowsOf("note").length, page.limit)

        addNote("searchrows", "zqy e again")
        show("e")
        const kinds = page.rows.map(r => r.kind).filter((k, i, all) => k !== "hint" && all[i - 1] !== k)
        compare(kinds.join(), "word,technique,note,comment,courseEntry")
        compare(rowsOf("comment").length, Programme.searchComments("e", page.limit + 1).length)
        verify(rowsOf("comment").length <= page.limit, "enough comments now: test their hint too")
        compare(page.kindOf("comment").hintName, "commentsMoreHint")
        compare(page.kindOf("comment").hint(page.limit), "More than 50 comments found. Add a word to narrow the search.")
        for (const hint of hints) {
            compare(rowsOf(hint.kind).length, page.limit, hint.kind)
            const i = page.rows.findIndex(r => r.kind === "hint" && r.data.name === hint.name)
            compare(page.rows[i - 1].kind, hint.kind)
            compare(page.rows[i].section, headings[hint.kind])
            compare(itemOf(i, hint.name).text, hint.text)
        }
    }
}

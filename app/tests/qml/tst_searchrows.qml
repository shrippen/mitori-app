import QtQuick
import QtTest
import Mitori

// What a hit of the search says (SearchPage): the addition of its technique tells two of one name apart.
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

    // Nine techniques of 5th Kyu are an "Ikkyo": a note's hit says which one it is about.
    function test_note() {
        const all = techniques("aikido")
        const varied = all.find(r => r.extra && !r.nr && r.attackExtra)
        verify(varied !== undefined, "a technique with an addition and an attack with one")
        verify(noteLine(varied).startsWith(varied.title + " (" + varied.extra + ") · " + varied.attack + " (" + varied.attackExtra + ") · "), noteLine(varied))

        const form = techniques("shinkitoho").find(r => r.nr && r.extra)
        verify(form !== undefined, "a form with a number and an addition")
        verify(noteLine(form).startsWith(form.title + " · " + form.extra + " · "), noteLine(form))
    }
}

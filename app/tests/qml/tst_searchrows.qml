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
        const hit = { title: "Ikkyo", extra: "Omote", excerpt: "…" }
        compare(page.rowText({ kind: "comment", data: hit }), "Ikkyo (Omote)")
        const third = { title: "Kiri-otoshi", extra: "Migi", nr: 3, excerpt: "…" }
        compare(page.rowText({ kind: "comment", data: third }), "Kiri-otoshi")
        compare(page.rowSubtitle({ kind: "comment", data: third }), "Migi · …")
    }

    function test_note() {
        const all = ["k5", "k4", "k3", "k2", "k1"].reduce((rows, g) => rows.concat(Programme.entries("aikido", g)), [])
        const technique = all.find(r => r.kind === "entry" && r.extra && !r.nr)
        verify(technique !== undefined, "a technique with an addition")
        const line = page.rowSubtitle({ kind: "note", data: { entry: technique.id, created: new Date(2026, 10, 1) } })
        verify(line.startsWith(technique.title + " (" + technique.extra + ")"), line)
    }
}

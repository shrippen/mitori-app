import QtQuick
import QtTest
import Mitori
import "qrc:/qt/qml/Mitori/qml/technique.js" as Technique

// How a technique is written (technique.js), the same in every list.
TestCase {
    name: "Technique"
    when: windowShown
    visible: true

    function test_names_data() {
        return [
            { tag: "plain", t: { title: "Ikkyo" }, name: "Ikkyo", numbered: "Ikkyo", addition: "" },
            { tag: "addition", t: { title: "Ikkyo", extra: "Omote" }, name: "Ikkyo (Omote)", numbered: "Ikkyo (Omote)", addition: "" },
            { tag: "number", t: { title: "Kiri-otoshi", extra: "Migi", nr: 3 }, name: "Kiri-otoshi", numbered: "3 · Kiri-otoshi", addition: "Migi" },
            { tag: "gone", t: {}, name: "", numbered: "", addition: "" }
        ]
    }
    function test_names(row) {
        compare(Technique.name(row.t), row.name)
        compare(Technique.numbered(row.t), row.numbered)
        compare(Technique.addition(row.t), row.addition)
    }

    function test_attack() {
        compare(Technique.attack({ attack: "Katate-dori", attackExtra: "Ai-hanmi" }), "Katate-dori (Ai-hanmi)")
        compare(Technique.attack({ attack: "Tsuki" }), "Tsuki")
        compare(Technique.attack({}), "")
    }

    // Two rows of one name and attack are told apart by their addition, on every page with a list.
    function test_rows_differ() {
        const twins = Programme.entries("aikido", "k5").filter(r => r.kind === "entry" && r.attackExtra
                                                                    && r.title === "Shiho-nage")
        verify(twins.length > 1, twins.length)
        const made = Qt.createComponent("qrc:/qt/qml/Mitori/qml/PlayerTrainingList.qml")
        verify(made.status === Component.Ready, made.errorString())
        const list = createTemporaryObject(made, this, { playlist: twins, current: 0, practised: 0 })
        const rows = Array.from(list.children).filter(c => c.objectName === "trainingRow")
        compare(rows.length, twins.length)
        for (let i = 0; i < rows.length; ++i) {
            verify(rows[i].subtitle.indexOf(Technique.attack(twins[i])) === 0, rows[i].subtitle)
        }
    }

    // The technique map names its columns as the programme does.
    function test_map_columns() {
        const made = Qt.createComponent("qrc:/qt/qml/Mitori/qml/TechniqueMapPage.qml")
        verify(made.status === Component.Ready, made.errorString())
        const page = createTemporaryObject(made, this, { width: 800, height: 600 })
        compare(page.attackName({ title: "Katate-dori", extra: "Ai-hanmi" }), "Katate-dori (Ai-hanmi)")
    }

    // The end of an exam round and a conflict name the technique as the lists do.
    function test_round_and_conflict() {
        const made = (name, props) => {
            const c = Qt.createComponent("qrc:/qt/qml/Mitori/qml/" + name + ".qml")
            verify(c.status === Component.Ready, c.errorString())
            return createTemporaryObject(c, this, props)
        }
        const end = made("ExamEndPage", { points: [], discipline: "shinkitoho", grade: "shoden" })
        compare(end.subtitle({ nr: 3, title: "Kiri-otoshi", extra: "Migi", group: "Odachi" }), "Migi · Odachi")

        const twin = Programme.entries("aikido", "k5").find(r => r.kind === "entry" && r.attackExtra)
        const conflicts = made("ConflictsPage", {})
        const name = conflicts.where({ kind: "note", parent: twin.id })
        verify(name.indexOf(Technique.attack(twin)) > 0, name)
    }
}

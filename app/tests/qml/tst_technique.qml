import QtTest
import "qrc:/qt/qml/Mitori/qml/technique.js" as Technique

// How a technique is written (technique.js), the same on every page.
TestCase {
    name: "Technique"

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
}

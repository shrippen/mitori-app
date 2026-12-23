import QtQuick
import QtTest
import Mitori
import "qrc:/qt/qml/Mitori/qml/practicedays.js" as PracticeDays

// The levels of a practice day, one scale for every calendar, and their legend.
TestCase {
    id: test

    name: "PracticeDays"
    when: windowShown

    function test_levels() {
        const levels = [0, 1, 2, 3, 5, 6, 9, 10, 40].map(n => PracticeDays.level(n))
        compare(levels.join(" "), "0 1 1 2 2 3 3 4 4")
    }

    // Today's legend is a case of the main test.
    function test_legend_of_every_calendar() {
        for (const [name, legendName] of [["StatsPage", "statsLegend"], ["YearsPage", "yearsLegend"]]) {
            const component = Qt.createComponent("qrc:/qt/qml/Mitori/qml/" + name + ".qml")
            verify(component.status === Component.Ready, component.errorString())
            const page = createTemporaryObject(component, test.Window.contentItem, { width: 420, height: 800 })
            const legend = findChild(page, legendName)
            compare(legend.model.map(m => m.text).join(" "), "no practice 1–2 techniques 3–5 6–9 10 and more", name)
        }
    }
}

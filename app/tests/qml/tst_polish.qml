import QtQuick
import QtTest
import org.kde.kirigami as Kirigami
import Mitori

// The small things that make the pages look of one piece: common edges, columns that line up, and
// what changes fades instead of snapping.
TestCase {
    id: test

    name: "Polish"
    when: windowShown

    function made(name, properties) {
        const component = Qt.createComponent("qrc:/qt/qml/Mitori/qml/" + name + ".qml")
        verify(component.status === Component.Ready, component.errorString())
        return createTemporaryObject(component, test.Window.contentItem, Object.assign({ width: 420, height: 800 }, properties))
    }

    function all(item, check, found) {
        found = found || []
        for (const child of item.children) {
            if (child.visible && check(child)) {
                found.push(child)
            }
            all(child, check, found)
        }
        return found
    }
    function edge(item, page) {
        return Math.round(item.mapToItem(page, 0, 0).x)
    }

    // Grade chips, headings and the rows' text begin on one line.
    function test_programme_edge() {
        Programme.discipline = "aikido"
        const page = made("ProgrammePage")
        const list = findChild(page, "programmeList")
        tryVerify(() => list.count > 10 && all(list, i => i.objectName === "listRowText" || i.text === "Kamae-undo").length > 0)
        wait(100)
        const row = all(list, i => i.text === "Kamae-undo" && i.contentWidth > 0)[0]
        const chip = all(page, i => i.checkable === true && String(i.text).startsWith("5. Kyu"))[0]
        const heading = all(list, i => i.title !== undefined && i.japanese !== undefined)[0]
        compare(edge(chip, page), edge(row, page), "chips and rows")
        compare(edge(heading, page), edge(row, page), "headings and rows")
    }

    // One digit or two: the titles stand below each other.
    function test_course_columns() {
        const course = day => ({ title: "Lehrgang", first: day, last: day, place: "Mainz", teacher: "", entries: 0 })
        const one = made("CourseRow", { height: 60, course: course("2027-01-03") })
        const two = made("CourseRow", { height: 60, course: course("2027-01-31") })
        const title = row => all(row, i => i.text === "Lehrgang" && i.contentWidth > 0)[0]
        compare(edge(title(one), one), edge(title(two), two))

        // The longest day fits its column.
        const long = made("CourseRow", { height: 60, course: course("2026-09-30") })
        const day = all(long, i => i.text === long.leadingText && i.contentWidth > 0)[0]
        verify(day.implicitWidth <= long.leadingWidth, day.implicitWidth + " in " + long.leadingWidth)
    }

    // Another grade fades in, also in the platform's styles (their fade had no time).
    function test_change_fades() {
        verify(Kirigami.Units.longDuration > 0)
        verify(Look.stateDuration > 0, "a change of state takes " + Look.stateDuration + " ms")
        const page = made("ProgrammePage")
        const list = findChild(page, "programmeList")
        compare(list.opacity, 1)
        page.grade = "k3"
        verify(list.opacity < 1)
        tryCompare(list, "opacity", 1)
    }

    // A bold name keeps the style's face (Shinki: PT Sans, once the platform's).
    function test_strong_face() {
        const page = made("StatsPage")
        const names = all(page, i => i.font !== undefined && i.font.bold && String(i.text).startsWith("5. Kyu"))
        verify(names.length > 0)
        compare(names[0].font.family, Look.defaultFont.family)
        compare(names[0].font.pixelSize, Look.strongFont.pixelSize)
    }
}

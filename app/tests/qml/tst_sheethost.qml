import QtQuick
import QtTest
import Mitori

// The technique sheet opens notes, comment, videos and player itself, from the page it knows.
TestCase {
    id: test

    name: "SheetHost"
    when: windowShown

    function test_every_page() {
        for (const name of ["ProgrammePage", "TechniqueMapPage", "SearchPage", "TodayPage", "LessonPackagePage"]) {
            const component = Qt.createComponent("qrc:/qt/qml/Mitori/qml/" + name + ".qml")
            verify(component.status === Component.Ready, component.errorString())
            const properties = { width: 420, height: 800 }
            if (name === "LessonPackagePage") {
                properties.uid = "none"
            }
            const page = createTemporaryObject(component, test.Window.contentItem, properties)
            if (name === "TodayPage") {
                page.openSheet(Programme.entries("aikido", "k5").find(r => r.kind === "entry"))
            }
            const sheet = findChild(page, "techniqueSheet")
            compare(sheet.host, page, name)
            compare(sheet.plays, name === "ProgrammePage" ? TechniqueBody.Plays.InHost : TechniqueBody.Plays.InPlayer, name)
            sheet.close()
        }
    }
}

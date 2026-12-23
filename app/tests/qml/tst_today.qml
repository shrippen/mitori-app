import QtQuick
import QtTest
import Mitori

// "Practice today" while it stands: its hint about techniques without a video follows the videos on
// the device, with nothing practised in between.
TestCase {
    id: test

    name: "Today"
    when: windowShown

    property var window: null
    property var realFolder: null

    function initTestCase() {
        const component = Qt.createComponent("Mitori", "Main")
        verify(component.status === Component.Ready, component.errorString())
        window = component.createObject(null, { width: 420, height: 800 })
        window.show()
        tryVerify(() => window.pageStack.currentItem !== null)
        realFolder = Videos.folder
    }
    function cleanupTestCase() {
        window.destroy()
    }
    function cleanup() {
        Videos.folder = realFolder
    }

    function test_videos_come_and_go() {
        Videos.folder = standInVideos
        Programme.discipline = "aikido"
        PracticeGrade.setGrade("aikido", "k5")
        window.pageStack.push(Qt.resolvedUrl("qrc:/qt/qml/Mitori/qml/TodayPage.qml"))
        const page = window.pageStack.currentItem
        const hint = findChild(page, "noVideoHint")
        verify(page.due.length > 0, "techniques due")
        compare(page.playable.length, page.due.length, "every due one has its stand-in")
        tryVerify(() => !hint.visible)

        Videos.folder = uiShotsDir
        compare(page.playable.length, 0, "the videos went")
        tryVerify(() => hint.visible)

        Videos.folder = standInVideos
        compare(page.playable.length, page.due.length, "the videos came")
        tryVerify(() => !hint.visible)
    }
}

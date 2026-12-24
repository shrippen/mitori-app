import QtQuick
import QtTest
import Mitori

// "Practice today" while it stands: its hint about techniques without a video follows the videos on
// the device, with nothing practised in between.
PageCase {
    id: test

    name: "Today"

    property var realFolder: null

    function setUp() {
        realFolder = Videos.folder
    }
    function cleanup() {
        Videos.folder = realFolder
    }

    function test_videos_come_and_go() {
        Videos.folder = standInVideos
        Programme.discipline = "aikido"
        PracticeGrade.setGrade("aikido", "k5")
        const page = push("TodayPage")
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

import QtQuick
import QtTest
import Mitori

// ChoiceBar holds one choice in two controls: segments, or a drop-down where they do not fit.
TestCase {
    id: test

    name: "ChoiceBar"
    when: windowShown
    visible: true
    width: 400
    height: 200

    Component {
        id: barComponent

        ChoiceBar {
            property int picked: 0

            width: 400
            model: ["Aikido", "Daitoryu", "Shinki Toho"]
            currentIndex: picked
            onActivated: index => picked = index
        }
    }

    function part(item, holds) {
        for (const child of item.children) {
            const found = holds(child) ? child : part(child, holds)
            if (found) {
                return found
            }
        }
        return null
    }

    // Turned between two picks: the segments show what the drop-down chose.
    function test_turned_between_picks() {
        const bar = createTemporaryObject(barComponent, test)
        verify(bar.fits)
        waitForRendering(bar)
        const second = part(bar, i => i.text === "Daitoryu" && i.visible)
        mouseClick(second)
        compare(bar.picked, 1)

        bar.width = 100
        verify(!bar.fits)
        bar.picked = 2
        bar.width = 400
        const segments = part(bar, i => i.visible && i.model !== undefined && i.currentIndex !== undefined)
        compare(segments.currentIndex, 2)
    }
}

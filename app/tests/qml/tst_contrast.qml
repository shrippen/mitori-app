import QtQuick
import QtTest
import Mitori

// What marks a control stands out at 3:1 (WCAG 1.4.11) in the style shown: an unpicked level, an
// open dot, the rest of a progress bar.
TestCase {
    id: test

    name: "Contrast"
    when: windowShown

    readonly property real needed: 3

    Component {
        id: dotsComponent

        LookLevelDots { value: 1 }
    }
    Component {
        id: filledComponent

        LookLevelDots { value: 1; count: 1; color: Look.levelColor(1) }
    }
    Component {
        id: pickerComponent

        LookLevelPicker { width: 400; value: 1 }
    }
    Component {
        id: barComponent

        LookProgressBar { width: 200; value: 0.3 }
    }

    function luminance(c) {
        const part = x => x <= 0.04045 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4)
        return 0.2126 * part(c.r) + 0.7152 * part(c.g) + 0.0722 * part(c.b)
    }
    function ratio(color, ground) {
        const a = luminance(Qt.tint(ground, color)), b = luminance(ground)
        return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05)
    }
    // The frames in an item, in reading order. A rectangle without one reads as a pure black pen, a
    // colour no style has.
    function frames(item) {
        let all = []
        for (const child of item.children) {
            if (!child.visible) {
                continue
            }
            if (child.border !== undefined && child.border.width > 0
                    && !Qt.colorEqual(child.border.color, "#000000")) {
                all.push(child)
            }
            all = all.concat(frames(child))
        }
        return all
    }

    function test_marks_data() {
        return [
            { tag: "an unpicked level", component: pickerComponent },
            { tag: "an open dot", component: dotsComponent },
            { tag: "a filled dot", component: filledComponent },
            { tag: "the rest of a bar", component: barComponent }
        ]
    }
    function test_marks(data) {
        const all = frames(createTemporaryObject(data.component, test.Window.contentItem))
        verify(all.length > 0, data.tag + " has no edge")
        const ground = Look.backgroundColor
        const reached = ratio(all[all.length - 1].border.color, ground)
        verify(reached >= needed, data.tag + ": " + reached.toFixed(2) + ":1")
    }
}

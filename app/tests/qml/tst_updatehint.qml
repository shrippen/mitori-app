import QtQuick
import QtTest
import Mitori

// The hint that a newer Mitori is out, on the start page and its switch in Appearance.
TestCase {
    id: test

    name: "UpdateHint"
    when: windowShown

    // On the window: the TestCase itself is invisible, and all in it.
    function made(name) {
        const component = Qt.createComponent("qrc:/qt/qml/Mitori/qml/" + name + ".qml")
        verify(component.status === Component.Ready, component.errorString())
        return createTemporaryObject(component, test.Window.contentItem, { width: 420, height: 800 })
    }

    function test_hint() {
        const page = made("StartPage")
        const hint = findChild(page, "appUpdate")
        verify(!hint.visible, "nothing newer known")
        compare(findChild(page, "appUpdateOpen"), null, "built, though nobody sees it")
        hint.available = true
        verify(hint.visible)
        verify(findChild(page, "appUpdateOpen").visible && findChild(page, "appUpdateLater").visible)
        wait(200)
        let done = false
        page.grabToImage(result => {
            result.saveToFile(uiShotsDir + "/1-start-update.png")
            done = true
        })
        tryVerify(() => done)
    }

    function test_switch() {
        const page = made("AppearancePage")
        const check = findChild(page, "updateCheck")
        verify(check.visible && check.checked)
        check.toggle()
        check.toggled()
        verify(!Updates.enabled)
        check.toggle()
        check.toggled()
        verify(Updates.enabled)
    }
}

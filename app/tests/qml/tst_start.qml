import QtQuick
import QtTest
import Mitori

// What the window does before any page is visited.
TestCase {
    id: test

    name: "Start"
    when: windowShown

    // The sync is made with the window (Main.syncService): else its runs after the start and once
    // a day would wait for the first change.
    function test_sync_made_with_window() {
        const component = Qt.createComponent("Mitori", "Main")
        verify(component.status === Component.Ready, component.errorString())
        const window = createTemporaryObject(component, null, { width: 420, height: 800 })
        verify(window.syncService !== undefined, "Main does not hold the sync")
        compare(window.syncService, Sync)
    }
}

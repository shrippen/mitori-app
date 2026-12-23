import QtQuick
import QtTest
import Mitori

// "Backup and sync" on its own, without the app's window (tst_ui.qml).
TestCase {
    id: test

    name: "SyncPage"
    when: windowShown
    width: 420
    height: 800

    // Every item below `item`.
    function allChildren(item) {
        let all = []
        for (const child of item.children) {
            all.push(child)
            all = all.concat(allChildren(child))
        }
        return all
    }

    // On the window: the TestCase itself is invisible, and all in it.
    function made() {
        const component = Qt.createComponent("qrc:/qt/qml/Mitori/qml/BackupPage.qml")
        verify(component.status === Component.Ready, component.errorString())
        return createTemporaryObject(component, test.Window.contentItem, { width: test.width, height: test.height })
    }

    function shot(page, name) {
        let done = false
        page.grabToImage(result => {
            result.saveToFile(uiShotsDir + "/" + name + ".png")
            done = true
        })
        tryVerify(() => done)
    }

    // A device's data on the server that cannot be read says why and what helps; http says that
    // anyone can read along.
    function test_3f_sync_unreadable_device() {
        const page = made()
        Sync.enabled = true
        const rows = findChild(page, "syncDevices")
        const device = archive => ({ id: "x", name: "Tablet", synced: new Date(), archive: archive })
        const hint = () => allChildren(rows.itemAt(0)).find(c => c.titleText !== undefined && c.importance !== undefined)
        const forget = () => findChild(rows.itemAt(0), "syncForget")

        rows.devices = [device(Sync.Fine)]
        tryVerify(() => rows.count === 1)
        verify(!hint().visible && !forget().visible)
        rows.devices = [device(Sync.Newer)]
        tryVerify(() => rows.count === 1 && hint().visible)
        verify(hint().text.indexOf("Update Mitori") >= 0, hint().text)
        verify(!forget().visible, "deleting does not help: that device has news")
        rows.devices = [device(Sync.Damaged)]
        tryVerify(() => rows.count === 1 && forget() && forget().visible)
        verify(hint().titleText.indexOf("Tablet") >= 0, hint().titleText)

        const open = findChild(page, "syncOpenConnection")
        verify(!open.visible)
        open.open = true
        verify(open.visible)
        page.flickable.contentY = open.mapToItem(page.flickable.contentItem, 0, 0).y - 20
        shot(page, "4f-sync-unreadable")
        Sync.enabled = false
        verify(!open.visible)
    }

    // Every kind of rows the summary counts is named by the preview.
    function test_3c_backup_kinds() {
        const page = made()
        const url = "file://" + uiShotsDir + "/sicherung-arten.zip"
        verify(Backup.save(url), Backup.errorString)
        const summary = Backup.inspect(url)
        const kinds = Object.keys(summary).filter(key => summary[key].added !== undefined)
        verify(kinds.length > 0)

        for (const kind of kinds) {
            const one = { [kind]: { "added": 1, "holds": 1 } }
            verify(page.changes(one).indexOf("1 new") >= 0, kind + " not in the changes")
            compare(page.amounts(one, "holds", 0).length, 1, kind + " not in the amounts")
        }
        Backup.discard()
    }
}

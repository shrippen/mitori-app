import QtQuick
import QtTest
import org.kde.kirigami as Kirigami
import Mitori

// Style and language change while the app runs (Appearance): the window built anew, the texts
// retranslated, nothing lost. Run by tst_ui from Leinen (ctest look) and from Shinki (look_shinki),
// in a file of its own: tst_ui.qml holds page types of the start's style through its own uses.
// The CPU time of a change: look_cpu and look_cpu_shinki, each a process of its own.
TestCase {
    id: test

    name: "Look"
    when: windowShown

    property var window: null
    readonly property int startStyle: uiShinki ? Appearance.Style.Shinki : Appearance.Style.Leinen
    readonly property int otherStyle: uiShinki ? Appearance.Style.Kante : Appearance.Style.Shinki
    readonly property string startName: uiShinki ? "Shinki" : "Leinen"
    readonly property string otherName: uiShinki ? "Kante" : "Shinki"
    readonly property string pages: "qrc:/qt/qml/Mitori/qml/"
    // ms CPU of the fastest of `switchRuns` changes, as tst_allnotes: the machine's other work only
    // adds, so the fastest is the app's own cost. Most measured on a busy machine (load 9–17),
    // debug build: Leinen to Shinki 584 (budget 1.3 times), Shinki to Kante 1618 (mostly 856–916;
    // budget 1.2 times).
    readonly property int switchBudget: uiShinki ? 1950 : 760
    readonly property int switchRuns: 5
    readonly property string switchCase: "Look::test_style_switch_cpu"
    readonly property int scrolled: 200
    readonly property int startScrolled: 50

    function initTestCase() {
        Appearance.setLanguage(Appearance.Language.English)
        const component = Qt.createComponent("Mitori", "Main")
        verify(component.status === Component.Ready, component.errorString())
        window = component.createObject(null, { width: 420, height: 800 })
        window.show()
        tryVerify(() => window.pageStack.currentItem !== null)
        compare(Appearance.window, window)
    }

    function init() {
        failOnWarning(/Binding loop/)
        failOnWarning(/ReferenceError/)
        failOnWarning(/TypeError/)
        failOnWarning(/is not a type/)
    }

    // Kirigami 6.31 crashes on a pop in the last moments of a slide: ColumnView::setCurrentIndex
    // hands the focus to the page below, a Behavior on that makes Qt run the slide's end there and
    // then, which takes the current item away (SIGSEGV in QQuickItem::size). A tap does not get
    // here, a page does not take taps while it slides; a test does.
    function popPage() {
        tryVerify(() => !window.pageStack.columnView.moving, 5000, "the slide ends")
        // A page may have gone during the wait (TrainingEndPage): the start menu stays.
        if (window.pageStack.depth > 1) {
            window.pageStack.pop()
        }
    }

    function cleanup() {
        Appearance.setLanguage(Appearance.Language.English)
        toStyle(startStyle)
        window.width = 420
        window.height = 800
        while (window.pageStack.depth > 1)
            popPage()
    }

    function allChildren(item) {
        let all = []
        for (let i = 0; i < item.children.length; i++) {
            all.push(item.children[i])
            all = all.concat(allChildren(item.children[i]))
        }
        return all
    }

    function findChildren(item, name) {
        return allChildren(item).filter(c => c.objectName === name)
    }

    // Applies a style as a tap does; returns when the new window stands.
    function toStyle(style) {
        if (Appearance.style === style && Appearance.running === style) {
            return
        }
        const old = Appearance.window
        Appearance.setStyle(style)
        tryVerify(() => Appearance.window !== old && Appearance.window !== null)
        window = Appearance.window
        tryVerify(() => window.pageStack.currentItem !== null)
    }

    function shot(name) {
        wait(300)
        let done = false
        window.pageStack.grabToImage(result => {
            result.saveToFile(uiShotsDir + "/" + name + ".png")
            done = true
        })
        tryVerify(() => done)
    }

    function push(page, properties) {
        window.pageStack.push(Qt.resolvedUrl(pages + page + ".qml"), properties || {})
        tryVerify(() => window.pageStack.currentItem && window.pageStack.currentItem.title !== undefined)
        // A page that makes a part after it is drawn (TodayPage): with it.
        tryVerify(() => window.pageStack.currentItem.built !== false)
        return window.pageStack.currentItem
    }

    function openAppearance() {
        const settings = push("SettingsPage")
        findChild(settings, "appearanceButton").clicked()
        tryVerify(() => window.pageStack.depth === 3 && window.pageStack.currentItem.keptPage === "AppearancePage.qml")
        return window.pageStack.currentItem
    }

    function tile(page, name, text) {
        const found = findChildren(page, name).find(t => t.text === text)
        verify(found, name + " " + text)
        return found
    }

    function standingPreviews(page) {
        const all = findChildren(page, "lookPreview")
        verify(all.length > 0)
        tryVerify(() => all.every(p => p.ready), 20000, "every preview stands")
        return all
    }

    // The file selector reached the new window: Look, the head instead of Kirigami's bar, a
    // component's own file.
    function verifyStyle(shinki) {
        compare(Look.shinki, shinki)
        compare(window.pageStack.globalToolBar.style,
                shinki ? Kirigami.ApplicationHeaderStyle.None : Kirigami.ApplicationHeaderStyle.Auto)
        compare(findChild(window, "lookHead").implicitHeight > 0, shinki)
        compare(uiCatalog.drawnByShinki(findChild(window.pageStack.currentItem, "introButton")), shinki)
    }

    // The window does not show its building up: a cover in the style's ground (Look.backgroundColor)
    // lies over it from its creation until its pages stand and some frames are drawn.
    function test_build_up_covered() {
        const component = Qt.createComponent("Mitori", "Main")
        verify(component.status === Component.Ready, component.errorString())
        const fresh = component.createObject(null, { width: 420, height: 800 })
        fresh.show()
        compare(fresh.covered, true, "covered at once")
        const cover = findChild(fresh, "buildCover")
        verify(cover, "the cover exists")
        compare(cover.visible, true)
        verify(Qt.colorEqual(cover.color, Look.backgroundColor), "in the ground of the style")
        tryVerify(() => !fresh.covered, 10000, "the cover goes once settled")
        compare(cover.visible, false)
        // Main adopted itself as the app's window (Appearance): the test's own is it again.
        Appearance.adopt(window)
        fresh.destroy()
    }

    // A change of style hands over a window that is covered, and there is a window all the time.
    function test_style_change_covered() {
        let covered = null
        let windows = -1
        const seen = () => {
            covered = Appearance.window.covered
            windows = uiCatalog.windowCount()
        }
        Appearance.windowChanged.connect(seen)
        const old = Appearance.window
        Appearance.setStyle(otherStyle)
        tryVerify(() => Appearance.window !== old && Appearance.window !== null)
        Appearance.windowChanged.disconnect(seen)
        compare(covered, true, "the new window is covered when it is handed over")
        verify(windows >= 1, "a window stands")
        window = Appearance.window
        tryVerify(() => !window.covered, 10000, "and uncovers once settled")
    }

    // Both ways: the same pages come back, the old window is gone, Back still works, the window
    // turns, the bars take the new ground.
    function test_style_both_ways() {
        const windows = uiCatalog.windowCount()
        const page = openAppearance()
        uiCatalog.watch(window)
        uiCatalog.watch(page)
        verifyStyle(uiShinki)
        const bar = String(Appearance.barColor)     // a copy: a colour read is a live reference
        verify(Qt.colorEqual(bar, Look.backgroundColor))
        standingPreviews(page)
        shot("look-" + startName)
        page.flickable.contentY = scrolled
        window.x = 321
        window.y = 123

        toStyle(otherStyle)
        compare(uiCatalog.watchedAlive(), 0, "old window and page gone")
        compare(uiCatalog.windowCount(), windows)
        compare(Appearance.running, otherStyle)
        compare(window.pageStack.depth, 3)
        compare(window.pageStack.currentItem.keptPage, "AppearancePage.qml")
        compare(window.pageStack.get(1).keptPage, "SettingsPage.qml")
        compare(window.width, 420)
        compare(window.height, 800)
        compare(window.x, 321, "X11: the window stays where it was")
        compare(window.y, 123)
        verifyStyle(!uiShinki)
        tryVerify(() => window.pageStack.currentItem.flickable.contentY === scrolled, 5000, "the same place on the page")
        verify(Qt.colorEqual(Appearance.barColor, Look.backgroundColor))
        verify(!Qt.colorEqual(Appearance.barColor, bar), "the bars follow")
        standingPreviews(window.pageStack.currentItem)
        shot("look-" + otherName)

        // Sideways and back.
        window.width = 800
        window.height = 420
        wait(100)
        window.width = 420
        window.height = 800

        toStyle(startStyle)
        compare(window.pageStack.depth, 3)
        verifyStyle(uiShinki)
        verify(Qt.colorEqual(Appearance.barColor, bar))

        // Back through the kept pages, as the Back key.
        window.back()
        tryVerify(() => window.pageStack.currentItem.keptPage === "SettingsPage.qml")
        window.back()
        tryVerify(() => window.pageStack.currentIndex === 0)
    }

    // The change of style costs little CPU: the fastest of a few, from the page of the setting.
    // In a process of its own (ctest look_cpu): Kirigami 6.31 keeps the contexts of every page it
    // destroyed, so each change in the same process costs more than the one before (2200 ms after
    // this file's other cases, 540 alone).
    function test_style_switch_cpu() {
        if (Qt.application.arguments.indexOf(switchCase) < 0) {
            skip("in a process of its own: ctest " + (uiShinki ? "look_cpu_shinki" : "look_cpu"))
        }
        openAppearance()
        let fastest = Infinity
        for (let i = 0; i < switchRuns; i++) {
            const startedCpu = uiCatalog.cpuMs()
            toStyle(otherStyle)
            fastest = Math.min(fastest, uiCatalog.cpuMs() - startedCpu)
            toStyle(startStyle)
        }
        console.log("change of style:", fastest, "ms CPU, fastest of", switchRuns)
        verify(fastest <= switchBudget, fastest + " ms CPU")
    }

    // The arrow keys go from tile to tile in every style: the grid is Kante's, the tile the look's.
    function test_start_tiles_by_arrows() {
        window.width = 420
        window.height = 800
        for (const style of [Appearance.Style.Breeze, Appearance.Style.Kante, Appearance.Style.Shinki]) {
            toStyle(style)
            const start = window.pageStack.get(0)
            const tile = key => findChild(start, key + "Tile")
            tryVerify(() => tile("stats").visible && tile("stats").height > 0)
            wait(100)
            tile("today").forceActiveFocus(Qt.TabFocusReason)
            for (const [key, next] of [[Qt.Key_Down, "exam"], [Qt.Key_Right, "stats"], [Qt.Key_Up, "today"]]) {
                keyClick(key)
                verify(tile(next).visualFocus, "style " + style + ": " + next + " in focus")
            }
            // Down to the last row the page goes along: the tile in focus stands whole in view.
            for (const next of ["exam", "courses", "glossary"]) {
                keyClick(Qt.Key_Down)
                verify(tile(next).visualFocus, "style " + style + ": " + next + " in focus")
                const top = () => tile(next).mapToItem(start.flickable, 0, 0).y
                tryVerify(() => top() >= 0 && top() + tile(next).height <= start.flickable.height + 1, 2000,
                          "style " + style + ": " + next + " in view, from " + top())
            }
        }
    }

    // Back on the start page it stands where it was left, not at the tile touched last: the focus
    // returns to that tile. Enter opens the tile in focus, as Space does.
    function test_start_stays_after_back() {
        window.width = 420
        window.height = 800
        for (const style of [Appearance.Style.Kante, Appearance.Style.Shinki]) {
            toStyle(style)
            const start = window.pageStack.get(0)
            const glossary = findChild(start, "glossaryTile")
            tryVerify(() => glossary.visible && glossary.height > 0)
            wait(100)
            glossary.forceActiveFocus(Qt.TabFocusReason)
            keyClick(Qt.Key_Return)
            tryCompare(window.pageStack, "depth", 2, 5000, "style " + style + ": Enter opens the tile")
            popPage()
            start.flickable.contentY = 0
            push("AppearancePage")
            popPage()
            tryVerify(() => glossary.activeFocus, 5000, "style " + style + ": the focus is back")
            wait(100)
            compare(start.flickable.contentY, 0, "style " + style)
            // Nor does it move when another app came to the front and went.
            const other = createTemporaryQmlObject("import QtQuick; Window { width: 100; height: 100; transientParent: null }", window)
            other.show()
            other.requestActivate()
            tryVerify(() => !window.active)
            window.requestActivate()
            tryVerify(() => window.active && glossary.activeFocus)
            wait(100)
            compare(start.flickable.contentY, 0, "style " + style + ": after another app")
            // The next move of the focus is followed.
            keyClick(Qt.Key_Up)
            verify(findChild(start, "coursesTile").activeFocus)
            tryVerify(() => start.flickable.contentY > 0, 2000, "style " + style + ": follows again")
        }
    }

    // The start tiles are all as high, in every style, on a phone and a tablet: the exam tile's
    // short hint made it smaller than the others.
    function test_start_tiles_equal_height() {
        const names = ["todayTile", "examTile", "statsTile", "coursesTile", "mapTile", "glossaryTile", "notesTile"]
        const sizes = [{ w: 360, h: 640 }, { w: 420, h: 800 }, { w: 1000, h: 600 }]
        const styles = [Appearance.Style.Breeze, Appearance.Style.Material, Appearance.Style.Kante, Appearance.Style.Leinen, Appearance.Style.Shinki]
        for (const style of styles) {
            toStyle(style)
            for (const size of sizes) {
                window.width = size.w
                window.height = size.h
                const start = window.pageStack.get(0)
                const tiles = names.map(n => findChild(start, n))
                tryVerify(() => tiles.every(t => t.visible && t.height > 0))
                wait(100)
                const where = "style " + style + ", " + size.w + "x" + size.h + ": "
                for (const t of tiles) {
                    // A cell's fractional height rounds apart by a pixel.
                    fuzzyCompare(t.height, tiles[0].height, 1, where + t.objectName + " is as high as " + tiles[0].objectName)
                }
            }
        }
    }

    // Kirigami's bar: the item of the page stack with a ground of its own (ToolBarPageHeader, the
    // page's bar; PageRowGlobalToolBarUI, the stack's).
    function globalBar() {
        const bars = allChildren(window.pageStack).filter(c => c.visible && c.background
                                                              && c.maximumHeight !== undefined && c.separatorVisible !== undefined)
        verify(bars.length > 0, "the bar stands")
        return bars[0]
    }

    // The bar carries the page ground and the window's text (KanteWindowScope), not the
    // platform's Header colours. The scope goes on the bar once it stands, a moment after the page.
    function verifyBar(label) {
        const theme = window.contentItem.Kirigami.Theme
        tryVerify(() => Qt.colorEqual(globalBar().background.color, Look.backgroundColor), 2000,
                  label + ": ground " + globalBar().background.color + ", expected " + Look.backgroundColor)
        const text = globalBar().Kirigami.Theme.textColor
        verify(Qt.colorEqual(text, theme.textColor), label + ": text " + text + ", expected " + theme.textColor)
    }

    function test_bar_themed_data() {
        return [
            { tag: "phone", width: 420, height: 800, style: Kirigami.ApplicationHeaderStyle.ToolBar },
            { tag: "tablet", width: 1280, height: 800, style: Kirigami.ApplicationHeaderStyle.ToolBar },
            { tag: "phone breadcrumb", width: 420, height: 800, style: Kirigami.ApplicationHeaderStyle.Breadcrumb },
            { tag: "tablet titles", width: 1280, height: 800, style: Kirigami.ApplicationHeaderStyle.Titles }
        ]
    }
    // Kirigami's bar (Kante, Leinen) takes the style's colours, on the start page and a pushed
    // one, and again after a change of style. The bar styles of a phone and a tablet (Android)
    // are set here: the desktop of the test takes the ToolBar style.
    function test_bar_themed(data) {
        if (uiShinki) {
            skip("Shinki carries its own head (LookHead)")
        }
        window.width = data.width
        window.height = data.height
        window.pageStack.globalToolBar.style = data.style
        verifyBar("Leinen start " + data.tag)
        push("SettingsPage")
        verifyBar("Leinen pushed " + data.tag)

        toStyle(Appearance.Style.Kante)
        window.width = data.width
        window.height = data.height
        window.pageStack.globalToolBar.style = data.style
        verifyBar("Kante pushed " + data.tag)
        popPage()
        verifyBar("Kante start " + data.tag)
        push("SettingsPage")
        toStyle(Appearance.Style.Leinen)
        verifyBar("Leinen again " + data.tag)
    }

    // The start page keeps its place too, below the kept pages.
    function test_start_page_place() {
        // Low enough for the tiles to scroll.
        window.height = 360
        const flick = window.pageStack.get(0).flickable
        tryVerify(() => flick.contentHeight - flick.height >= startScrolled)
        flick.contentY = startScrolled
        openAppearance()
        toStyle(otherStyle)
        tryVerify(() => window.pageStack.get(0).flickable.contentY === startScrolled, 5000, "the start page's place")
    }

    // A place beyond the page's end ends at its end; once settled the page does not jump back to
    // it when it grows later (the page is narrower, its text wraps).
    function test_scroll_to_clamps() {
        // Low enough for the page to scroll.
        window.height = 360
        const flick = push("BackupPage").flickable
        const far = flick.contentHeight + 5000
        window.scrollTo(flick, far)
        tryVerify(() => flick.contentY > 0 && flick.contentY === flick.contentHeight + flick.bottomMargin - flick.height,
                  5000, "the page's end")
        wait(window.scrollSettle + 200)
        flick.contentY = 0
        const height = flick.contentHeight
        window.width = 240
        tryVerify(() => flick.contentHeight !== height, 5000, "the page changed")
        wait(100)
        compare(flick.contentY, 0)
    }

    // A tap on the tile itself, there and back; a tile of the running style does nothing.
    function test_style_by_tap() {
        const page = openAppearance()
        const old = window
        tile(page, "styleTile", startName).clicked()
        wait(50)
        compare(Appearance.window, old, "the running style: no new window")
        for (const name of [otherName, startName]) {
            const before = window
            tile(window.pageStack.currentItem, "styleTile", name).clicked()
            tryVerify(() => Appearance.window !== before)
            window = Appearance.window
            tryVerify(() => window.pageStack.depth === 3)
            standingPreviews(window.pageStack.currentItem)
        }
        compare(Appearance.running, startStyle)
        compare(Appearance.style, startStyle)
    }

    // The wizard: a change of style comes back on the same step.
    function test_style_in_wizard() {
        const welcome = push("WelcomePage")
        findChild(welcome, "welcomeNext").clicked()
        toStyle(otherStyle)
        compare(window.pageStack.depth, 2)
        compare(window.pageStack.currentItem.step, 1)
        compare(findChild(window.pageStack.currentItem, "welcomeSteps").currentIndex, 1)
        verify(findChildren(window.pageStack.currentItem, "styleTile").length >= 3)
    }

    // A note being typed when the window goes is saved (PlayerView); the service is the same one.
    function test_draft_kept() {
        const id = "draft-entry"
        const count = Practice.notes(id).length
        const service = Practice
        const page = window.pageStack.push(Qt.resolvedUrl("DraftPage.qml"), { entryId: id })
        findChild(page, "noteField").text = "Entwurf beim Stilwechsel"

        toStyle(otherStyle)
        const notes = Practice.notes(id)
        compare(notes.length, count + 1)
        verify(notes.some(n => n.text === "Entwurf beim Stilwechsel"))
        verify(Practice === service, "the service stayed")
    }

    // A popped page goes when its slide ends, while the app runs: only then is a draft saved
    // (PlayerView), and the system may kill the app any time after. A new height stops Kirigami's
    // slide without ending it: Shinki's head on the start menu, the keyboard closing, a turn.
    function test_popped_page_goes_data() {
        return [{ tag: "as it is", height: 800 }, { tag: "new height during the slide", height: 700 }]
    }
    function test_popped_page_goes(data) {
        const slidIn = page => () => page.mapToItem(window.contentItem, 0, 0).x === 0
        const id = "popped-entry-" + data.height
        const count = Practice.notes(id).length
        const draft = window.pageStack.push(Qt.resolvedUrl("DraftPage.qml"), { entryId: id })
        tryVerify(slidIn(draft), 5000, "slid in")
        findChild(draft, "noteField").text = "Entwurf beim Zurück"

        popPage()
        window.height = data.height
        tryVerify(() => Practice.notes(id).length === count + 1, 5000, "the draft is saved")
        window.height = 800

        const grades = push("GradesPage")
        tryVerify(slidIn(grades), 5000, "slid in")
        let gone = false
        grades.Component.destruction.connect(() => { gone = true })

        popPage()
        window.height = data.height
        tryVerify(() => gone, 5000, "GradesPage destroyed")
    }

    // A text still in focus when the style changes is saved: the window takes the focus first.
    // The sync server's field saves on leaving it.
    function test_settings_field_kept() {
        const before = Sync.server
        Sync.enabled = true
        const backup = push("BackupPage")
        const field = findChild(backup, "syncServer")
        const server = "https://feld.example.org/"
        window.requestActivate()
        tryVerify(() => window.active)
        field.forceActiveFocus()
        tryVerify(() => field.activeFocus)
        field.text = server

        toStyle(otherStyle)
        compare(Sync.server, server)
        Sync.setAccount(before, Sync.user, "", Sync.deviceName)
        Sync.enabled = false
    }

    // The same beside the list.
    function test_field_kept_beside_list() {
        const before = Sync.server
        Sync.enabled = true
        const host = listHost(1280, 800)
        // The pane once, and the page through show(), the row's own way: after a click on the row
        // the pane was no longer found here (cause not known; tst_ui covers the click).
        const pane = paneOf(host)
        tryVerify(() => pane.item && pane.item.title === "Videos", 5000)
        verify(host.show("BackupPage.qml", {}))
        tryVerify(() => pane.item && pane.item.title === "Backup and sync", 5000)
        const field = findChild(pane.item, "syncServer")
        const server = "https://daneben.example.org/"
        window.requestActivate()
        tryVerify(() => window.active)
        field.forceActiveFocus()
        tryVerify(() => field.activeFocus)
        field.text = server

        toStyle(otherStyle)
        compare(Sync.server, server)
        Sync.setAccount(before, Sync.user, "", Sync.deviceName)
        Sync.enabled = false
    }

    function paneOf(host) {
        return findChild(host, "pagePane")
    }
    function listHost(width, height) {
        window.width = width
        window.height = height
        wait(100)
        const host = push("ListAndPage", { listSource: "SettingsPage.qml" })
        tryVerify(() => host.width === width)
        return host
    }

    // Settings on a tablet, Appearance chosen in it, upright and sideways: a change of style, both
    // ways, and of language bring back the same thing in the same place, and rows still work.
    function test_list_and_page_kept_data() {
        return [ { tag: "upright", width: 800, height: 1280, upright: true },
                 { tag: "sideways", width: 1280, height: 800, upright: false } ]
    }
    function test_list_and_page_kept(data) {
        let host = listHost(1280, 800)
        tryVerify(() => host.wide)
        const chooseAppearance = () => {
            findChild(host, "appearanceButton").clicked()
            tryVerify(() => paneOf(host).item && paneOf(host).item.keptPage === "AppearancePage.qml", 5000)
        }
        chooseAppearance()
        window.setGeometry(window.x, window.y, data.width, data.height)
        tryVerify(() => host.width === data.width && host.wide === !data.upright)

        const paneFlick = () => paneOf(host).item.flickable
        const listFlick = () => findChild(host, "listPane").item.flickable
        tryVerify(() => paneFlick().contentHeight - paneFlick().height >= scrolled, 20000, "the page scrolls")
        paneFlick().contentY = scrolled
        const depth = window.pageStack.depth

        for (const style of [otherStyle, startStyle]) {
            toStyle(style)
            host = window.pageStack.currentItem
            compare(window.pageStack.depth, depth)
            compare(host.keptPage, "ListAndPage.qml")
            compare(host.everWide, true, "still a tablet")
            tryVerify(() => paneOf(host).item && paneOf(host).item.keptPage === "AppearancePage.qml", 5000, "the page came back")
            verify(paneOf(host).item.visible, "and shows")
            compare(host.showsPage, data.upright)
            compare(findChild(host, "listPane").visible, !data.upright)
            compare(host.title, data.upright ? "Appearance" : "Settings")
            // The old place, or the page's end where it is shorter in this style.
            tryVerify(() => paneFlick().contentY === Math.min(scrolled, paneFlick().contentHeight + paneFlick().bottomMargin - paneFlick().height)
                      && paneFlick().contentY > 0, 5000, "the same place on the page")
        }

        // A language: the same page, in the new words.
        const page = paneOf(host).item
        tile(page, "languageTile", "Deutsch").clicked()
        compare(paneOf(host).item, page)
        compare(host.title, data.upright ? "Darstellung" : "Einstellungen")
        compare(host.showsPage, data.upright)
        verify(page.visible)
        Appearance.setLanguage(Appearance.Language.English)
        compare(host.title, data.upright ? "Appearance" : "Settings")

        if (!data.upright) {
            return
        }
        // Back to the list, a row opens in the page again: a tablet still.
        window.back()
        tryVerify(() => !host.showsPage)
        tryVerify(() => window.pageStack.currentItem === host)
        compare(window.pageStack.depth, depth)
        findChild(host, "backupButton").clicked()
        tryVerify(() => host.showsPage && paneOf(host).item && paneOf(host).item.title === "Backup and sync", 5000)
        compare(window.pageStack.depth, depth)
    }

    // What stood there by itself comes back too, also upright in front of the list.
    function test_list_and_page_first_kept() {
        const uid = Courses.create("Kurs", "2030-01-05", "2030-01-06", "", "")
        window.width = 1280
        window.height = 800
        wait(100)
        const backup = { source: "BackupPage.qml", props: {} }
        let host = push("ListAndPage", { listSource: "CoursesPage.qml", first: backup })
        tryVerify(() => host.wide)
        tryVerify(() => paneOf(host).item && paneOf(host).item.title === "Backup and sync")

        toStyle(otherStyle)
        host = window.pageStack.currentItem
        tryVerify(() => paneOf(host).item && paneOf(host).item.title === "Backup and sync", 5000, "the same page")
        verify(!host.chosen)

        host.chosen = host.first
        window.setGeometry(window.x, window.y, 800, 1280)
        tryVerify(() => host.showsPage)
        toStyle(startStyle)
        host = window.pageStack.currentItem
        tryVerify(() => host.showsPage && paneOf(host).item && paneOf(host).item.title === "Backup and sync", 5000)
        window.back()
        tryVerify(() => !host.showsPage)

        popPage()
        Courses.remove(uid)
    }

    // German and English both ways, with pages there before the change: their texts, models built
    // in C++ (Practice.levelNames, Appearance.styles, AllNotes), dates and numbers.
    function test_language_both_ways() {
        const page = openAppearance()
        const settings = window.pageStack.get(1)
        const start = window.pageStack.get(0)
        const first = window
        const todayEnglish = findChild(start, "todayTile").text

        // A note on a technique that left the programme: its row's title comes from the catalog.
        verify(Practice.addNote("gone-from-programme", "note"))
        const notes = allNotes.createObject(test)
        const goneTitle = () => notes.rows.find(r => r.entry === "gone-from-programme").title
        compare(goneTitle(), "Technique no longer in the programme")
        compare(page.title, "Appearance")
        compare(Practice.levelNames[4], "exam-ready")

        tile(page, "languageTile", "Deutsch").clicked()
        compare(Appearance.language, Appearance.Language.German)
        compare(Appearance.window, first, "the window stays")
        compare(page.title, "Darstellung")
        compare(settings.title, "Einstellungen")
        verify(findChild(settings, "appearanceButton").subtitle.indexOf("Stil") === 0)
        verify(findChild(start, "todayTile").text !== todayEnglish)
        compare(Practice.levelNames[4], "prüfungsreif")
        compare(goneTitle(), "Technik nicht mehr im Programm")
        tryVerify(() => findChildren(page, "styleTile").some(t => t.hint === "Kante in hellem Leinen"))
        compare(Qt.locale().name.substring(0, 2), "de")
        compare(Number(1.5).toLocaleString(Qt.locale(), "f", 1), "1,5")
        compare(new Date(2026, 0, 2).toLocaleDateString(Qt.locale(), "MMMM"), "Januar")
        // Qt's own words (a dialog's Cancel) follow, where Qt's catalog is installed.
        if (uiCatalog.qtCatalogThere()) {
            compare(qsTranslate("QPlatformTheme", "Cancel"), "Abbrechen")
        }
        standingPreviews(page)
        shot("look-de-" + startName)

        tile(page, "languageTile", "English").clicked()
        compare(page.title, "Appearance")
        compare(settings.title, "Settings")
        compare(findChild(start, "todayTile").text, todayEnglish)
        compare(Practice.levelNames[4], "exam-ready")
        compare(goneTitle(), "Technique no longer in the programme")
        compare(Qt.locale().name.substring(0, 2), "en")
        compare(Number(1.5).toLocaleString(Qt.locale(), "f", 1), "1.5")
        compare(new Date(2026, 0, 2).toLocaleDateString(Qt.locale(), "MMMM"), "January")
        compare(qsTranslate("QPlatformTheme", "Cancel"), "Cancel")
        notes.destroy()
    }

    // The programme data in the app's language (x_en of mitori-daten), with pages there before the
    // change: the start page's tiles, the programme dates, a note's technique (AllNotes), the
    // glossary and the search; ids stay.
    function test_programme_language() {
        Programme.discipline = "aikido"
        const page = openAppearance()
        const start = window.pageStack.get(0)
        const entry = Programme.entries("aikido", "k5").find(r => r.kind === "entry")
        verify(Practice.addNote(entry.id, "language"))
        const notes = allNotes.createObject(test)
        const noteTitle = () => notes.rows.find(r => r.entry === entry.id).title
        const hint = name => findChild(start, name).hint
        const dates = () => findChildren(page, "programmeDate").map(l => l.text).join("\n")
        const meaning = word => Glossary.words.find(w => w.word === word).meaning

        const english = () => {
            verify(/\d(st|nd|rd|th) Kyu/.test(hint("programmeTile")), hint("programmeTile"))
            tryVerify(() => /\d(st|nd|rd|th) Kyu/.test(hint("examTile")), 5000, hint("examTile"))
            verify(dates().includes("As of"), dates())
            verify(noteTitle().includes("5th Kyu"), noteTitle())
            compare(meaning("Koshi-nage"), "hip throw")
            verify(Programme.search("2 variants").length > 0)
            compare(Programme.search("2 Arten").length, 0)
            compare(Programme.entries("aikido", "k5").find(r => r.kind === "entry").id, entry.id)
        }
        english()

        tile(page, "languageTile", "Deutsch").clicked()
        verify(/\d\. Kyu/.test(hint("programmeTile")), hint("programmeTile"))
        tryVerify(() => /\d\. Kyu/.test(hint("examTile")), 5000, hint("examTile"))
        verify(dates().includes("Stand"), dates())
        verify(noteTitle().includes("5. Kyu"), noteTitle())
        compare(meaning("Koshi-nage"), "Hüftwurf")
        verify(Programme.search("2 Arten").length > 0)
        compare(Programme.search("2 variants").length, 0)

        tile(page, "languageTile", "English").clicked()
        english()
        Practice.deleteNote(Practice.notes(entry.id)[0].uid)
        notes.destroy()
    }

    // The language survives a change of style, and the new window's pages speak it.
    function test_language_then_style() {
        openAppearance()
        Appearance.setLanguage(Appearance.Language.German)
        toStyle(otherStyle)
        compare(window.pageStack.currentItem.title, "Darstellung")
        compare(window.pageStack.get(1).title, "Einstellungen")
        Appearance.setLanguage(Appearance.Language.English)
        compare(window.pageStack.currentItem.title, "Appearance")
    }

    // The previews: each style and language has one, drawn by the style's own components, its
    // texts in the language asked for; a tap on one applies it.
    function test_previews() {
        const page = openAppearance()
        const previews = standingPreviews(page)
        const styles = findChildren(page, "styleTile")
        const languages = findChildren(page, "languageTile")
        compare(languages.length, 3)
        compare(previews.length, styles.length + languages.length)

        const shinki = previews.find(p => p.look === Appearance.Style.Shinki)
        const leinen = previews.find(p => p.look === Appearance.Style.Leinen)
        verify(uiCatalog.drawnByShinki(findChild(shinki.sample, "sampleButton")), "Shinki's button")
        verify(!uiCatalog.drawnByShinki(findChild(leinen.sample, "sampleButton")), "Kante's button")

        // The language's tiles come after the styles': their words in the running style.
        const german = previews[styles.length + Appearance.Language.German]
        const english = previews[styles.length + Appearance.Language.English]
        compare(findChild(german.sample, "sampleChip").text, "prüfungsreif")
        compare(findChild(english.sample, "sampleChip").text, "exam-ready")
        compare(uiCatalog.drawnByShinki(findChild(german.sample, "sampleButton")), uiShinki)
        shot("look-previews-" + startName)

        // A tap on the sample chooses too.
        const flick = page.flickable
        flick.contentY = german.mapToItem(flick.contentItem, 0, 0).y - 20
        wait(50)
        const before = window
        mouseClick(german)
        compare(Appearance.language, Appearance.Language.German)
        compare(Appearance.window, before)
    }

    Component {
        id: allNotes

        AllNotes {
            practice: Practice
            courses: Courses
            programme: Programme
        }
    }
}

import QtQuick
import QtTest

// The base of the cases that run the app's window: starts it, opens and closes pages, ends it.
// A file sets `name` and overrides the hooks below, never initTestCase() or cleanupTestCase(),
// which would silently replace these (tests/test_pagecase.py). From another folder: import "../qml".
TestCase {
    when: windowShown

    // Requested: for cases with keys, which need the window active.
    enum Activation { AsShown, Requested }
    // Kept: after a change of style the window is Appearance's and cannot be destroyed here.
    enum Ending { Destroyed, Kept }

    property var window: null
    property int startWidth: 420
    property int startHeight: 800
    property int activation: PageCase.Activation.AsShown
    property int ending: PageCase.Ending.Destroyed
    // ms; the limits only tell a hang from a slow machine.
    property int startLimit: 5000
    readonly property int slideLimit: 15000
    readonly property string pages: "qrc:/qt/qml/Mitori/qml/"

    // Hooks: before the window is made, once it stands, before and after it goes.
    function beforeWindow() {}
    function openWindow() {
        window = showMain(mainComponent())
    }
    function setUp() {}
    function tearDown() {}
    function afterClose() {}

    function initTestCase() {
        beforeWindow()
        openWindow()
        setUp()
    }
    function cleanupTestCase() {
        tearDown()
        if (ending === PageCase.Ending.Destroyed) {
            window.destroy()
        }
        afterClose()
    }

    function mainComponent() {
        const component = Qt.createComponent("Mitori", "Main")
        verify(component.status === Component.Ready, component.errorString())
        return component
    }
    function showMain(component) {
        const made = component.createObject(null, { width: startWidth, height: startHeight })
        made.show()
        tryVerify(() => made.pageStack.currentItem !== null, startLimit)
        if (activation === PageCase.Activation.Requested) {
            made.requestActivate()
            tryVerify(() => made.active)
        }
        return made
    }

    // The page on top stands: a page takes no click while it slides, however long that takes.
    function slidIn() {
        const page = window.pageStack.currentItem
        tryVerify(() => !window.pageStack.columnView.moving && page.enabled
                        && Math.abs(page.mapToItem(window.contentItem, 0, 0).x) < 1, slideLimit, "the page has slid in")
    }
    function push(name, properties) {
        window.pageStack.push(Qt.resolvedUrl(pages + name + ".qml"), properties || {})
        tryVerify(() => window.pageStack.currentItem && window.pageStack.currentItem.title !== undefined)
        // A page that makes a part after it is drawn (TodayPage): with it.
        tryVerify(() => window.pageStack.currentItem.built !== false)
        slidIn()
        return window.pageStack.currentItem
    }

    // Pops and returns while the page still slides out.
    // Kirigami 6.31 crashes on a pop in the last moments of a slide: ColumnView::setCurrentIndex
    // hands the focus to the page below, a Behavior on that makes Qt run the slide's end there and
    // then, which takes the current item away (SIGSEGV in QQuickItem::size). A tap does not get
    // here, a page does not take taps while it slides; a test does.
    function startPop() {
        tryVerify(() => !window.pageStack.columnView.moving && window.pageStack.currentItem.enabled, slideLimit,
                  "the slide ends")
        // A page may have gone during the wait (TrainingEndPage): the start menu stays.
        if (window.pageStack.depth > 1) {
            window.pageStack.pop()
        }
    }
    function popPage() {
        startPop()
        slidIn()
    }
    // Back to the start page.
    function popAll() {
        while (window.pageStack.depth > 1) {
            popPage()
        }
        slidIn()
    }
}

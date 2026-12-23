pragma ComponentBehavior: Bound

import QtQuick
import org.kde.kirigami as Kirigami

// The programme list by keyboard: scrolling, Tab from row to row, F6 to the pane beside it and
// back.
//
//   ┌ list ─────┬ pane ─────────┐
//   │ Up, Down  │               │
//   │ Tab: rows │ ◄── F6 ──►    │
//   └───────────┴───────────────┘
QtObject {
    id: keys

    objectName: "listKeys"
    required property Item host
    required property ListView rowList
    required property Item pane
    // The list's rows.
    required property var rows
    required property bool twoPanes

    // The rows differ in height: until the list made the last ones, its height is an estimate and
    // End stopped a few pixels short. Once they are made, once more.
    readonly property Timer endAgain: Timer {
        interval: 0
        onTriggered: {
            if (!keys.rowList.atYEnd) {
                keys.rowList.positionViewAtEnd()
            }
        }
    }

    // The keys scroll the list as ScrollablePage did (Up, Down, Page Up, Page Down, Home, End).
    // Keys the small player or the sheet beside the list leaves (Up, Down, Page Up, Page Down, End)
    // stay with them.
    function scrollBy(dy) {
        keys.rowList.contentY = Math.max(keys.rowList.originY, Math.min(keys.rowList.originY + keys.rowList.contentHeight - keys.rowList.height, keys.rowList.contentY + dy))
    }
    function inPlayer() {
        return keys.inside(keys.host.Window.activeFocusItem, keys.pane)
    }
    // From the page and from a focused row (the list passes them on before its ScrollView, which
    // would scroll a whole screen).
    function scrollKey(event) {
        if (inPlayer()) {
            return
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
            scrollBy((event.key === Qt.Key_Down ? 1 : -1) * Kirigami.Units.gridUnit * 2)
        } else if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) {
            scrollBy((event.key === Qt.Key_PageDown ? 1 : -1) * keys.rowList.height * 0.9)
        } else if (event.key === Qt.Key_Home) {
            keys.rowList.positionViewAtBeginning()
        } else if (event.key === Qt.Key_End) {
            keys.rowList.positionViewAtEnd()
            endAgain.start()
        } else {
            return
        }
        event.accepted = true
    }

    // A key of the page: F6 between the panes, else it may scroll the list.
    function press(event) {
        if (event.key === Qt.Key_F6 && keys.twoPanes) {
            keys.switchPane()
            event.accepted = true
            return
        }
        keys.scrollKey(event)
    }

    // F6, as the desktop has it: from the list to the player or the sheet beside it, and back to
    // where the focus was, without a Tab for every row.
    property Item listFocus: null
    property string listFocusId: ""     // its technique: the list makes its rows over while it scrolls
    function switchPane() {
        if (inPlayer()) {
            keys.focusList()
            return
        }
        keys.listFocus = keys.host.Window.activeFocusItem
        keys.listFocusId = keys.listFocus && keys.listFocus.entry ? keys.listFocus.entry.id : ""
        const first = keys.pane.nextItemInFocusChain(true)
        if (keys.inside(first, keys.pane)) {
            first.forceActiveFocus(Qt.TabFocusReason)
        }
    }
    function focusList() {
        const row = listFocusId === "" ? -1 : keys.rows.findIndex(r => r.id === listFocusId)
        if (row >= 0) {
            keys.rowList.positionViewAtIndex(row, ListView.Contain)
        }
        const kept = keys.listFocus && keys.listFocus.visible ? keys.listFocus : null
        const back = (row >= 0 ? keys.rowList.itemAtIndex(row) : kept) || keys.rowList
        back.forceActiveFocus(Qt.TabFocusReason)
    }

    // Tab and Shift+Tab from row to row in the list's order. The list reuses its rows, so the
    // window's focus chain (the order of the rows as items) left the list after a row or two.
    // Past the last row the focus leaves the list; before the first it goes to the list's head,
    // or leaves too when that holds nothing to focus.
    function tabRow(from, step, event) {
        const reason = step > 0 ? Qt.TabFocusReason : Qt.BacktabFocusReason
        event.accepted = true
        for (let i = from + step; i >= 0 && i < keys.rows.length; i += step) {
            const kind = keys.rows[i].kind
            if (kind !== "entry" && kind !== "info") {
                continue
            }
            keys.rowList.positionViewAtIndex(i, ListView.Contain)
            const row = keys.rowList.itemAtIndex(i) as Item
            if (row) {
                row.forceActiveFocus(reason)
            }
            return
        }
        // Before the first row the chips, which scroll with the rows.
        const chip = step < 0 ? keys.lastInHead() : null
        if (chip) {
            chip.forceActiveFocus(reason)
            keys.rowList.positionViewAtBeginning()
            return
        }
        // The next item of the window's chain outside the list (the small player, the header).
        let item = keys.host.Window.activeFocusItem
        for (let n = 0; item && n < 1000; n++) {
            item = item.nextItemInFocusChain(step > 0)
            if (item && !keys.inside(item, keys.rowList)) {
                item.forceActiveFocus(reason)
                return
            }
        }
    }
    // The last item that takes the focus in the list's head (its chips where they scroll), or null.
    function lastInHead() {
        const head = keys.rowList.headerItem
        let last = null
        let item = head ? head.nextItemInFocusChain(true) : null
        for (let n = 0; item && n < 1000 && keys.inside(item, head); n++) {
            last = item
            item = item.nextItemInFocusChain(true)
        }
        return last
    }

    // Tab stepped along the focus chain into the list's head ("All notes", then Tab): the list shows
    // it. Focus that only comes back (a page gone, a dialog closed, another window) moves nothing, and
    // a chip has no focusReason to tell them apart.
    property Item focusBefore: null
    readonly property Item focusNow: keys.host.Window.activeFocusItem
    onFocusNowChanged: {
        const before = focusBefore
        focusBefore = focusNow
        const head = keys.rowList.headerItem
        if (!before || !focusNow || !head || !keys.inside(focusNow, head)) {
            return
        }
        if (before.nextItemInFocusChain(true) === focusNow || before.nextItemInFocusChain(false) === focusNow) {
            keys.rowList.positionViewAtBeginning()
        }
    }
    function inside(item, ancestor) {
        for (let p = item; p; p = p.parent) {
            if (p === ancestor) {
                return true
            }
        }
        return false
    }
}

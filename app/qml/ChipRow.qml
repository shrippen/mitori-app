import QtQuick
import org.kde.kirigami as Kirigami

// Chips of which one is chosen, a radio group: one stop of the Tab key (the chosen chip), the arrow
// keys, Home and End go from chip to chip, Space or Enter chooses. The chips are its children.
Flow {
    id: row

    spacing: Kirigami.Units.smallSpacing

    readonly property var chips: children.filter(c => c.checkable === true && c.visible)
    readonly property Item stop: chips.find(c => c.activeFocus) || chips.find(c => c.checked) || chips[0] || null

    onChipsChanged: setStops()
    onStopChanged: setStops()
    function setStops() {
        for (const chip of chips) {
            chip.activeFocusOnTab = chip === stop
        }
    }

    function go(index, event) {
        event.accepted = index >= 0 && index < chips.length
        if (event.accepted) {
            chips[index].forceActiveFocus(Qt.TabFocusReason)
        }
    }
    Keys.onPressed: event => {
        const now = chips.findIndex(c => c.activeFocus)
        switch (event.key) {
        case Qt.Key_Left: row.go(now - 1, event); break
        case Qt.Key_Right: row.go(now + 1, event); break
        case Qt.Key_Home: row.go(0, event); break
        case Qt.Key_End: row.go(chips.length - 1, event); break
        }
    }
}

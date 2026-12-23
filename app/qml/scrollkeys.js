.pragma library

// Up/Down, Page Up/Down, Home and End scroll a flickable taller than its place (the mouse wheel
// does already). `line` is the height Up and Down move by.
function scroll(flickable, event, line) {
    const page = flickable ? flickable.height * 0.9 : 0
    const step = {
        [Qt.Key_Up]: -line, [Qt.Key_Down]: line,
        [Qt.Key_PageUp]: -page, [Qt.Key_PageDown]: page,
        [Qt.Key_Home]: -Infinity, [Qt.Key_End]: Infinity
    }[event.key]
    if (!flickable || step === undefined) {
        return
    }
    flickable.contentY = Math.max(0, Math.min(Math.max(0, flickable.contentHeight - flickable.height),
                                              flickable.contentY + step))
    event.accepted = true
}

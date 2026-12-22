import QtQuick
import Mitori

// What shows something else now fades in instead of snapping: `target` when `shows` changes
// (another grade, the next point of an exam). Not the first time: a new page slides in already.
//   LookArrive { target: list; shows: page.grade }
NumberAnimation {
    id: arrive

    property var shows
    property bool settled: false

    property: "opacity"
    from: 0
    to: 1
    duration: Look.stateDuration
    onShowsChanged: {
        if (settled) {
            restart()
        }
    }
    Component.onCompleted: settled = true
}

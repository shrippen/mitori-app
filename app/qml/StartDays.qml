pragma ComponentBehavior: Bound

import QtQuick
import Mitori
import "practicedays.js" as PracticeDays

// The last days as small squares, oldest first, today last: a month at a glance for the statistics
// tile. No labels, as the tiles have none; the statistics page has them.
Item {
    id: days

    // Techniques practised per day.
    property var counts: []
    readonly property int perRow: 10
    readonly property real spacing: Look.unit(3)
    readonly property real maxCell: Look.unit(16)
    readonly property real cell: Math.max(1, Math.min(maxCell, Math.floor((width - spacing * (perRow - 1)) / perRow)))

    implicitWidth: Look.unit(120)
    implicitHeight: Math.ceil(counts.length / perRow) * (cell + spacing) - spacing

    Repeater {
        model: days.counts

        Rectangle {
            required property int index
            required property int modelData

            x: (index % days.perRow) * (days.cell + days.spacing)
            y: Math.floor(index / days.perRow) * (days.cell + days.spacing)
            width: days.cell
            height: days.cell
            color: Look.levelColor(PracticeDays.level(modelData))
        }
    }
}

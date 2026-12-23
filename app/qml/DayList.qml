pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import Mitori

// Notes or course entries by day, a heading over each day; the page gives the delegate (DayNote).
ColumnLayout {
    id: list

    enum Order { Written, NewestFirst }

    // [{created: Date, …}] in the order written.
    required property var items
    // Of the days; within a day always as written.
    property int order: DayList.Order.Written
    // The heading of a day (Date → string).
    required property var dayName
    required property Component delegate

    // [{key, day: Date, notes: [...]}]
    readonly property var days: {
        const result = []
        for (const n of list.items) {
            const key = n.created.toDateString()
            let day = result.find(d => d.key === key)
            if (!day) {
                day = { key: key, day: n.created, notes: [] }
                result.push(day)
            }
            day.notes.push(n)
        }
        return list.order === DayList.Order.NewestFirst ? result.reverse() : result
    }

    // Empty, it takes no room in the page's column.
    visible: days.length > 0
    spacing: Kirigami.Units.largeSpacing

    Repeater {
        model: list.days

        ColumnLayout {
            id: dayBlock

            required property var modelData

            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            LookSectionLabel {
                objectName: "dayName"
                text: list.dayName(dayBlock.modelData.day)
            }
            Repeater {
                model: dayBlock.modelData.notes
                delegate: list.delegate
            }
        }
    }
}

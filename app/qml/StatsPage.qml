pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import Mitori
import "grades.js" as Grades

// Statistics (clickdummy "Statistik"): the last 30 days in two figures, the practice days of the
// last half year on a calendar, and how each grade of a discipline sits. A technique counts once
// a day it was rated; the average of the last exam rounds of the discipline; the grades passed
// (My grades). "All years" shows every year on its own calendar (YearsPage).
Kirigami.ScrollablePage {
    id: page

    // ScrollablePage keeps the platform's colours (Theme.inherit: false): give it the style's, and
    // the style's page ground (Look: Kante or Shinki).
    property Item lookScope: LookScope { target: page }
    background: Rectangle { color: Look.backgroundColor }

    // {"YYYY-MM-DD": techniques} for half a year; re-read after a rating and on a new day.
    readonly property var perDay: Practice.revision >= 0 && Practice.today.getTime() > 0 ? Practice.practisedPerDay(26 * 7) : ({})
    // Today as a date; reading Practice.today makes it follow midnight.
    readonly property date todayDate: {
        Practice.today
        return new Date()
    }
    readonly property var last30: {
        const first = new Date(page.todayDate)
        first.setDate(first.getDate() - 29)
        const from = heat.isoDay(first)
        const days = Object.keys(page.perDay).filter(d => d >= from)
        return { days: days.length, techniques: days.reduce((sum, d) => sum + page.perDay[d], 0) }
    }
    property string discipline: Programme.discipline
    // The grades passed in the discipline, oldest first, and its next planned exam.
    readonly property var passed: Courses.revision >= 0 ? Courses.grades.filter(g => g.discipline === discipline).reverse() : []
    readonly property var exam: Courses.revision >= 0 ? Courses.nextExam(discipline) : ({})
    // The last eight exam rounds of the discipline, oldest first.
    readonly property var rounds: Practice.revision >= 0 ? Practice.rounds(discipline, 8) : []

    function averageText(value) {
        const rounded = Math.round(value * 10) / 10
        return Number.isInteger(rounded) ? String(rounded) : rounded.toLocaleString(Qt.locale(), "f", 1)
    }
    function roundText(round) {
        const grade = Programme.grades(page.discipline).find(g => g.id === round.grade)
        return [grade ? grade.name : round.grade, qsTr("%n technique(s)", "", round.count), qsTr("average")].join(" · ")
    }

    // Techniques on a day as a level of the calendar: 1–2, 3–5, 6–9, 10 and more (finer than the
    // clickdummy's 1–4 … 13+: a session rates a handful of techniques).
    readonly property var bounds: [1, 3, 6, 10]
    function levelOf(count) {
        return page.bounds.filter(b => count >= b).length
    }

    // On a tablet sideways: two columns in a page of its own width, in the middle.
    readonly property bool wide: Tablet.wide(width, height)
    leftPadding: wide ? Tablet.sidePadding(width, padding) : padding
    rightPadding: leftPadding

    title: qsTr("Statistics")

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        TwoColumns {
            wide: page.wide

            ColumnLayout {
                objectName: "last30Column"
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: Kirigami.Units.largeSpacing

                LookSectionLabel {
                    text: qsTr("Last 30 days")
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: Tablet.tight(page.width) ? 1 : 2
                    columnSpacing: Kirigami.Units.gridUnit * 2

                    LookKpi {
                        objectName: "practiceDays"
                        value: String(page.last30.days)
                        label: qsTr("practice days")
                    }
                    LookKpi {
                        objectName: "techniquesPractised"
                        value: String(page.last30.techniques)
                        label: qsTr("techniques practised")
                    }
                }
                LookLabel {
                    Layout.fillWidth: true
                    text: qsTr("A technique counts once on each day it is rated.")
                    color: Look.mutedTextColor
                    font: Look.smallFont
                    wrapMode: Text.Wrap
                }
            }
            ColumnLayout {
                objectName: "daysColumn"
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: Kirigami.Units.largeSpacing

                LookSectionLabel {
                    text: qsTr("Practice days")
                }
                Item {
                    id: heatBox

                    Layout.fillWidth: true
                    implicitHeight: heat.implicitHeight

                    LookCalendarHeatmap {
                        id: heat

                        objectName: "practiceHeatmap"
                        // As many weeks as fit, up to half a year.
                        weeks: Math.max(4, Math.min(26, Math.floor((heatBox.width - labelWidth + spacing) / step)))
                        endDate: page.todayDate
                        levels: {
                            const l = {}
                            for (const d in page.perDay) {
                                l[d] = page.levelOf(page.perDay[d])
                            }
                            return l
                        }
                        // Every day shown says what it was, also a day without practice: a text per
                        // count, not per day, from the heatmap's dates (no Date per day).
                        tips: {
                            const t = {}
                            const texts = { 0: qsTr("no practice") }
                            for (const cell of heat.cells) {
                                if (!cell.shown) {
                                    continue
                                }
                                const n = page.perDay[cell.iso] || 0
                                if (!(n in texts)) {
                                    texts[n] = qsTr("%n technique(s)", "", n)
                                }
                                t[cell.iso] = texts[n]
                            }
                            return t
                        }
                        Accessible.name: qsTr("Practice days")
                    }
                }
                LookButton {
                    objectName: "allYears"
                    icon.name: "view-calendar"
                    text: qsTr("All years …")
                    onClicked: page.Kirigami.PageStack.push(Qt.resolvedUrl("YearsPage.qml"))
                }
                LookLegend {
                    Layout.fillWidth: true
                    model: [{ color: Look.levelColor(0), text: qsTr("no practice") },
                            { color: Look.levelColor(1), text: qsTr("1–2 techniques") },
                            { color: Look.levelColor(2), text: "3–5" },
                            { color: Look.levelColor(3), text: "6–9" },
                            { color: Look.levelColor(4), text: qsTr("10 and more") }]
                }
            }
        }

        // The discipline over both columns on a tablet (the clickdummy), its heading then in the column.
        LookSectionLabel {
            visible: !page.wide
            Layout.topMargin: Kirigami.Units.largeSpacing
            text: qsTr("Rating by grade")
        }
        ChoiceBar {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            currentIndex: Programme.disciplines.findIndex(d => d.id === page.discipline)
            onActivated: index => page.discipline = Programme.disciplines[index].id
        }
        LookArrive {
            target: standing
            shows: page.discipline
        }
        TwoColumns {
            id: standing

            wide: page.wide

            ColumnLayout {
                objectName: "gradesColumn"
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: Kirigami.Units.largeSpacing

                LookSectionLabel {
                    visible: page.wide
                    text: qsTr("Rating by grade")
                }
                Repeater {
                    model: Programme.grades(page.discipline)

                    ColumnLayout {
                        id: gradeItem

                        required property var modelData
                        readonly property var rows: Programme.entries(page.discipline, modelData.id)

                        Layout.fillWidth: true
                        spacing: Look.unit(4)
                        visible: stand.ids.length > 0

                        RowLayout {
                            Layout.fillWidth: true

                            LookLabel {
                                Layout.fillWidth: true
                                text: gradeItem.modelData.name
                                strong: true
                            }
                            // The figures without hovering (touch): exam-ready of all techniques.
                            LookLabel {
                                objectName: "gradeFigure"
                                text: qsTr("%1 of %2 exam-ready").arg(stand.counts[4]).arg(stand.ids.length)
                                color: Look.mutedTextColor
                            }
                        }
                        GradeStand {
                            id: stand
                            readyShown: false

                            objectName: "statsGradeStand"
                            Layout.fillWidth: true
                            entries: gradeItem.rows
                            name: gradeItem.modelData.name
                            legend: false
                        }
                    }
                }
                LookLegend {
                    Layout.fillWidth: true
                    model: [4, 3, 2, 1, 0].map(l => ({ color: Look.levelColor(l), text: Practice.levelNames[l] }))
                }
            }
            ColumnLayout {
                objectName: "examColumn"
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: Kirigami.Units.largeSpacing

                // Exam mode: the average rating of each of the last rounds of the discipline, on a scale
                // from 1 (seen) to 4 (exam-ready). A round of all 1 keeps a sliver (minBarHeight), else it
                // would show no bar at all.
                LookSectionLabel {
                    Layout.topMargin: page.wide ? 0 : Kirigami.Units.largeSpacing
                    text: qsTr("Exam mode · average per round")
                }
                LookBarChart {
                    id: examChart

                    objectName: "examChart"
                    Layout.fillWidth: true
                    Layout.preferredHeight: Look.unit(160)
                    visible: page.rounds.length > 0
                    values: page.rounds.map(r => r.average)
                    labels: page.rounds.map(r => r.at.toLocaleDateString(Qt.locale(), qsTr("M/d", "date under a bar")))
                    minValue: 1
                    maxValue: 4
                    minBarHeight: Look.unit(3)
                    axis: true
                    axisTitle: qsTr("Average")
                    formatter: v => page.averageText(v)
                    // The read-out names the round: date (its title), grade, techniques and average.
                    partNames: hoverIndex >= 0 && hoverIndex < page.rounds.length ? [page.roundText(page.rounds[hoverIndex])] : []
                    Accessible.name: qsTr("Exam mode, average per round")

                    // Touch has no hover: a tap shows the read-out of its bar.
                    TapHandler {
                        onTapped: point => examChart.hoverIndex = examChart.barAt(point.position.x)
                    }
                }
                LookLabel {
                    objectName: "examRoundsText"
                    Layout.fillWidth: true
                    text: page.rounds.length > 0
                          ? qsTr("Vertical: average of the ratings (1 %1 … 4 %2). Horizontal: date of the round.")
                                .arg(Practice.levelNames[1]).arg(Practice.levelNames[4])
                          : qsTr("No round in the exam mode yet.")
                    color: Look.mutedTextColor
                    font: Look.smallFont
                    wrapMode: Text.Wrap
                }
            }
        }

        // My grades of the discipline, oldest first, and a planned exam.
        LookSectionLabel {
            Layout.topMargin: Kirigami.Units.largeSpacing
            text: qsTr("My grades")
        }
        Repeater {
            model: page.passed

            LookListRow {
                required property var modelData

                objectName: "statsGrade"
                Layout.fillWidth: true
                text: modelData.name
                subtitle: [Grades.shortDate(modelData.day), modelData.place].filter(x => x).join(" · ")
            }
        }
        LookLabel {
            objectName: "statsGradesText"
            Layout.fillWidth: true
            text: (page.passed.length === 0 ? qsTr("No grade entered yet.") : "")
                  + (page.exam.course ? (page.passed.length === 0 ? " " : "") + qsTr("Planned: %1, %2 in %3")
                         .arg(page.exam.name).arg(Grades.shortDate(page.exam.first)).arg(page.exam.place || page.exam.title) : "")
            visible: text !== ""
            color: Look.mutedTextColor
            wrapMode: Text.Wrap
        }
        LookButton {
            objectName: "editGrades"
            role: LookButton.Role.Quiet
            // Tab reaches it below the view: the page follows, or the focus is out of sight.
            onActiveFocusChanged: {
                if (activeFocus) {
                    page.flickable.contentY = Math.max(0, page.flickable.contentHeight - page.flickable.height)
                }
            }
            icon.name: "document-edit"
            text: qsTr("Edit my grades …")
            onClicked: page.Kirigami.PageStack.push(Qt.resolvedUrl("GradesPage.qml"))
        }
    }
}

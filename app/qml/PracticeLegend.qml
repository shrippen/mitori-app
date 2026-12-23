import QtQuick
import Mitori

// What the colours of a practice calendar mean (the levels of practicedays.js).
LookLegend {
    model: [{ color: Look.levelColor(0), text: qsTr("no practice") },
            { color: Look.levelColor(1), text: qsTr("1–2 techniques") },
            { color: Look.levelColor(2), text: "3–5" },
            { color: Look.levelColor(3), text: "6–9" },
            { color: Look.levelColor(4), text: qsTr("10 and more") }]
}

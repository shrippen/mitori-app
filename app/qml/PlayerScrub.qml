pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import Mitori

// The timeline of Kino with a mark every few seconds (the video has no chapters inside a
// technique's cut): 5 s for a short one, 10 and 30 s for a longer, never more than a dozen.
QQC2.Slider {
    id: scrub

    required property PlayerView view

    readonly property real span: Math.max(1, scrub.view.to - scrub.view.from)
    readonly property real tickMs: span <= 60000 ? 5000 : span <= 120000 ? 10000 : 30000

    from: scrub.view.from
    to: scrub.view.to > scrub.view.from ? scrub.view.to : scrub.view.from + 1
    value: scrub.view.position
    onMoved: scrub.view.moveTo(value)
    Accessible.name: qsTr("Position")

    LookSliderSkin {
        control: scrub
        trackColor: Qt.alpha(Look.stageTextColor, 0.3)
    }
    Repeater {
        model: Math.max(0, Math.ceil(scrub.span / scrub.tickMs) - 1)

        Rectangle {
            required property int index

            x: scrub.leftPadding + scrub.availableWidth * (index + 1) * scrub.tickMs / scrub.span - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: Look.borderWidth
            height: Look.unit(10)
            color: Qt.alpha(Look.stageTextColor, 0.6)
        }
    }
}

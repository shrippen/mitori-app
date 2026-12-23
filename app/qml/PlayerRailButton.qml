import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Controls.impl
import Mitori

// A button of the player on the dark ground: a symbol, its caption below (the buttons draw
// theirs in the middle, in their own ink).
LookToolButton {
    id: button

    property string symbol
    property string caption

    focusPolicy: Qt.TabFocus    // Space stays with the player
    display: QQC2.AbstractButton.IconOnly
    IconImage {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: button.caption !== "" ? -Look.unit(6) : 0
        sourceSize.width: Look.unit(22)
        sourceSize.height: Look.unit(22)
        color: Look.stageTextColor
        name: button.symbol
    }
    LookLabel {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        visible: button.caption !== ""
        text: button.caption
        color: Look.stageTextColor
        opacity: 0.7
        font: Look.smallFont
    }
}

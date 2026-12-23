import QtQuick
import Mitori

// The play button, in a circle under Shinki.
LookPlayButton {
    id: button

    required property PlayerView view

    readonly property string symbol: button.view.playing ? "media-playback-pause" : "media-playback-start"

    icon.name: symbol
    icon.color: Look.shinki ? "transparent" : Look.stageTextColor   // Shinki: white on red
    text: button.view.playing ? qsTr("Pause") : qsTr("Play")
    onClicked: button.view.togglePlay()
}

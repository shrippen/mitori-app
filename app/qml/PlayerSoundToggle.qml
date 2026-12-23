import QtQuick
import Mitori

// The player's switch for the sound, kept for the next start; always off in slow motion.
PlayerToggle {
    id: sound

    readonly property bool sounds: Levels.sound && sound.view.rate >= 1

    // On only where it sounds: slow motion is always silent.
    enabled: sound.view.rate >= 1     // a tap in slow motion would change it unseen
    checkable: true
    checked: sounds
    icon.name: sounds ? "audio-volume-high" : "audio-volume-muted"
    text: sound.view.rate < 1 ? qsTr("Silent in slow motion") : qsTr("Sound")
    onClicked: {
        checked = Qt.binding(() => sounds)
        Levels.setSound(Levels.sound ? Levels.Switch.Off : Levels.Switch.On)
    }
}

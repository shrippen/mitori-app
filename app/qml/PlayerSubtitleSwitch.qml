pragma ComponentBehavior: Bound

import QtQuick
import Mitori

// The subtitles' switch: one track toggles, several open a menu (Off, then each language by
// its own name). Only for a video that has tracks.
PlayerToggle {
    id: sw

    objectName: "subtitleButton"
    readonly property bool several: sw.view.subtitleTracks.length > 1
    visible: sw.view.subtitleTracks.length > 0
    checkable: false
    checked: sw.view.subtitleLanguage !== ""
    icon.name: "media-view-subtitles-symbolic"
    Accessible.name: qsTr("Subtitles")
    onClicked: {
        if (several) {
            menu.open()
        } else if (checked) {
            Videos.hideSubtitles()
        } else {
            Videos.showSubtitles()
        }
    }

    LookMenu {
        id: menu

        objectName: "subtitleMenu"
        // The entries' width follows the menu's (they fill it): the menu itself needs one.
        width: Look.unit(180)
        LookMenuItem {
            objectName: "subtitleOff"
            text: qsTr("Off")
            tick: sw.view.subtitleLanguage === "" ? LookMenuItem.Tick.On : LookMenuItem.Tick.Off
            onTriggered: Videos.hideSubtitles()
        }
        Repeater {
            model: sw.several ? sw.view.subtitleTracks : []

            LookMenuItem {
                required property var modelData

                objectName: "subtitleLanguage"
                text: modelData.name
                tick: sw.view.subtitleLanguage === modelData.language ? LookMenuItem.Tick.On : LookMenuItem.Tick.Off
                onTriggered: Videos.chooseSubtitles(modelData.language)
            }
        }
    }
}

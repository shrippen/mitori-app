import org.kde.kirigami as Kirigami
import Mitori

// A page with the player of a technique without a video, for its note field (tst_look.qml).
Kirigami.Page {
    required property string entryId

    PlayerView {
        anchors.fill: parent
        playlist: [{ id: entryId }]
    }
}

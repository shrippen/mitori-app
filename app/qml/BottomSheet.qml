import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import Mitori
import "scrollkeys.js" as ScrollKeys

// The frame of a sheet: under Shinki a sheet from the bottom, the whole width (the clickdummy);
// under the other styles a centred dialog with Kirigami's header. Its one child is the content,
// which under Shinki starts with a SheetHead.
Kirigami.Dialog {
    id: sheet

    // The content's item that takes the keys: the popup itself holds the focus when it opens.
    required property Item keysItem
    // The dialog's scrolling content (Kirigami puts the content into a ScrollView).
    readonly property Flickable flickable: ((contentItem as QQC2.ScrollView)?.contentItem as Flickable) ?? null
    readonly property bool shinkiSheet: Look.shinki

    // Scrolls a content taller than the window; from the content and from the header (Close may
    // hold the focus).
    function scrollKey(event) {
        ScrollKeys.scroll(sheet.flickable, event, Kirigami.Units.gridUnit * 2)
    }

    preferredWidth: Kirigami.Units.gridUnit * 24
    width: shinkiSheet && parent ? parent.width : Math.min(preferredWidth, absoluteMaximumWidth)
    // Centred without Kirigami's move on opening (y follows the opacity): with the Kamae exercise
    // the sheet grows while it fades in, and y ran into a binding loop.
    // From the bottom it grows with its content (a new last note); Kirigami's height stays as it opened.
    height: shinkiSheet && flickable ? Math.min(flickable.contentHeight + topPadding + bottomPadding + 2 * Look.borderWidth,
                                                maximumHeight)
                                     : implicitHeight
    y: parent ? (shinkiSheet ? Math.round(parent.height - height) : Math.round((parent.height - height) / 2)) : 0
    padding: shinkiSheet ? Look.unit(16) : Kirigami.Units.largeSpacing

    // The panel: the style's ground, its frame, no rounding (the clickdummy's sheet).
    background: Rectangle {
        color: Look.backgroundColor
        border.width: Look.borderWidth
        border.color: Look.ruleColor
    }

    // Not a content child: the dialog's scroll view sizes itself by its only child, the content.
    property Item lookScope: LookScope { target: sheet.contentItem }
    // The head lies beside the content: without it, its title and ✕ kept the platform's colours.
    property Item headScope: LookScope { target: sheet.header }

    // Kirigami's header with the keys above; under Shinki the sheet has its own head (SheetHead).
    header: Kirigami.DialogHeader {
        dialog: sheet
        visible: !sheet.shinkiSheet
        height: sheet.shinkiSheet ? 0 : implicitHeight
        contentItem: Kirigami.DialogHeaderTopContent {
            dialog: sheet
            // Kirigami's ✕ keeps the platform's colour whatever the scope says: dark on Kante's dark.
            showCloseButton: false

            LookToolButton {
                objectName: "sheetClose"
                icon.name: "window-close-symbolic"
                text: qsTr("Close")
                display: QQC2.AbstractButton.IconOnly
                onClicked: sheet.close()
            }
        }
        Keys.onPressed: event => sheet.scrollKey(event)
    }

    onOpened: sheet.keysItem.forceActiveFocus()
}

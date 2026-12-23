import QtQuick
import Kante

// Which of Kante's themes this engine shows: its dark one, its light one (Leinen), or neither, for
// the platform's colours. Under Shinki neither too: the few Kante components left there follow the
// window's theme, which carries Shinki's roles. One per engine:
// LookTheme { dark: …; light: … }
Item {
    id: theme

    required property bool dark
    required property bool light

    visible: false

    Binding {
        target: KanteStyle
        property: "kind"
        value: theme.dark || theme.light ? KanteStyle.Kind.Kante : KanteStyle.Kind.System
    }
    Binding {
        target: KanteStyle
        property: "preferDark"
        value: theme.dark
    }
    Binding {
        target: KanteStyle
        property: "preferLight"
        value: theme.light
    }
}

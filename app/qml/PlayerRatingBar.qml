import QtQuick
import Mitori

// The ratings at the right edge, or in the thumb zone: a tap rates, the training moves on.
PlayerRatings {
    id: bar

    required property PlayerView view

    entry: bar.view.current.id || ""
    onRated: {
        if (bar.view.training) {
            bar.view.nextOpen()
        }
    }
}

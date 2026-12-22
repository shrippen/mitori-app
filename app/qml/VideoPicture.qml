import QtMultimedia

// The video without its black bars: taller than its parent and shifted up, the parent clips them.
VideoOutput {
    // VideoPlace.crop: the visible part {y, h} of a picture `hoehe` lines high.
    property var crop: ({})
    readonly property real factor: crop.h ? parent.height / crop.h : 1

    width: parent.width
    height: crop.hoehe ? crop.hoehe * factor : parent.height
    y: crop.y ? -crop.y * factor : 0
    fillMode: VideoOutput.Stretch
}

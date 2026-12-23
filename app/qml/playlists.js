.pragma library

// The player's list around a technique: its grade's techniques with a video on the device, so that
// previous and next work from the search, the map and today too (clickdummy "player"). A Lernpaket's
// technique ("lern/…") has its package's list.
const LESSON_PREFIX = "lern/"

// Whether a row has a video on the device (the rule: Videos.playable). Reading videos.folder makes a
// binding that calls this follow videos that came or went: a call alone is not evaluated again.
function playable(videos, row) {
    return videos.folder !== undefined && videos.playable(row)
}

function around(programme, videos, library, entry) {
    if (String(entry.id).startsWith(LESSON_PREFIX)) {
        return inPackage(videos, library, entry.id)
    }
    const discipline = String(entry.id).split("/")[0]
    for (const grade of programme.grades(discipline)) {
        const rows = programme.entries(discipline, grade.id).filter(r => playable(videos, r))
        const index = rows.findIndex(r => r.id === entry.id)
        if (index >= 0) {
            return { playlist: rows, index: index }
        }
    }
    return { playlist: [entry], index: 0 }
}

// A Lernpaket's technique among its package's. Without a video on the device it is a list of its
// own; an unknown id gives an empty list and index -1.
function inPackage(videos, library, id) {
    const rows = library.rowsAround(id)
    const own = rows.find(r => r.id === id)
    if (!own) {
        return { playlist: [], index: -1 }
    }
    const playlist = rows.filter(r => playable(videos, r))
    const index = playlist.findIndex(r => r.id === id)
    if (index < 0) {
        return { playlist: [own], index: 0 }
    }
    return { playlist: playlist, index: index }
}

.pragma library

// What scrolls sideways on purpose may be wider (a tab row, a table, a year of days).
function scrollsSideways(item) {
    if (/HeatGrid/.test(String(item))) {
        return true
    }
    return item.contentWidth !== undefined && item.flickableDirection !== undefined
            && item.contentWidth > item.width + 1
}

// Only what can be seen: not the pages to the left, nor Kirigami's own tricks.
function shows(item) {
    return item.width > 0 && item.height > 0 && !/MouseArea/.test(String(item))
            && (item.text !== undefined || item.clicked !== undefined || item.source !== undefined)
}

// What of `root` goes past `right` in the window (QA round P3, P4): "LookButton 'Save' to 231".
function overflowing(content, root, right) {
    const found = []

    const walk = item => {
        if (!item.visible || item.opacity === 0 || scrollsSideways(item)) {
            return
        }

        const edge = item.mapToItem(content, item.width, 0).x
        if (item.mapToItem(content, 0, 0).x >= 0 && edge > right + 1 && shows(item)) {
            const name = String(item).split("_QML")[0].split("(")[0]
            found.push(name + " '" + (item.text || item.objectName || "") + "' to " + Math.round(edge))
        }

        for (let i = 0; i < item.children.length; ++i) {
            walk(item.children[i])
        }
    }

    walk(root)
    return found
}

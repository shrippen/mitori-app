.pragma library

// The average level of an exam round as text, always with one decimal and the language's
// separator: 3 → "3.0" ("3,0" in German).
function averageText(value) {
    return Number(value).toLocaleString(Qt.locale(), "f", 1)
}

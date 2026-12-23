.pragma library

// How much was practised on a day, as one of the calendar's levels: 1–2, 3–5, 6–9, 10 and more
// techniques (finer than the clickdummy's 1–4 … 13+: a session rates a handful). PracticeLegend
// says them in words.
const kLevelFrom = [1, 3, 6, 10]

// 0 (nothing) to 4: 4 techniques → 2.
function level(count) {
    return kLevelFrom.filter(from => count >= from).length
}

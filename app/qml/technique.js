.pragma library

// How a technique is written, the same in the lists of techniques. `t` is an entry of Programme or Library.

// "Ikkyo (Omote)"; one with a number has its addition in the line below (addition()).
function name(t) {
    return (t.title || "") + (t.extra && !t.nr ? " (" + t.extra + ")" : "")
}

// "3 · Kiri-otoshi": the name where no column shows the number.
function numbered(t) {
    return (t.nr ? t.nr + " · " : "") + name(t)
}

// The addition of a technique with a number, else "".
function addition(t) {
    return t.nr && t.extra ? t.extra : ""
}

// "Katate-dori (Ai-hanmi)", as the programme's headings.
function attack(t) {
    return (t.attack || "") + (t.attackExtra ? " (" + t.attackExtra + ")" : "")
}

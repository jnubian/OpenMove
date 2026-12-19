.pragma library
// Kalah 6x4. Board: 0-5 side 0 pits, 6 store 0, 7-12 side 1 pits, 13 store 1.
function newBoard() { var b = []; for (var i = 0; i < 14; i++) b.push(i % 7 === 6 ? 0 : 4); return b }
function store(s) { return 6 + 7 * s }
// returns {b, turn, extra, captured} ; pit is absolute index
function sow(b0, turn, pit) {
    var b = b0.slice(), n = b[pit], i = pit, skip = store(1 - turn), cap = 0
    b[pit] = 0
    while (n > 0) { i = (i + 1) % 14; if (i === skip) continue; b[i]++; n-- }
    var mine = i >= 7 * turn && i <= 7 * turn + 5
    if (mine && b[i] === 1 && b[12 - i] > 0) {
        cap = b[12 - i] + 1; b[store(turn)] += cap; b[i] = 0; b[12 - i] = 0 }
    var extra = i === store(turn)
    var over = sideEmpty(b, 0) || sideEmpty(b, 1)
    if (over) { for (var s = 0; s < 2; s++) for (var k = 7 * s; k < 7 * s + 6; k++) { b[store(s)] += b[k]; b[k] = 0 } }
    return { b: b, turn: extra && !over ? turn : 1 - turn, extra: extra && !over, cap: cap, over: over, last: i }
}
function sideEmpty(b, s) { for (var k = 7 * s; k < 7 * s + 6; k++) if (b[k]) return false; return true }
function moves(b, turn) { var m = []; for (var k = 7 * turn; k < 7 * turn + 6; k++) if (b[k]) m.push(k); return m }
function evalB(b, p) { // from p's view
    var e = (b[store(p)] - b[store(1 - p)]) * 10
    var mine = 0, theirs = 0
    for (var k = 0; k < 6; k++) { mine += b[7 * p + k]; theirs += b[7 * (1 - p) + k] }
    return e + (mine - theirs) * 1.5
}
function search(b, turn, depth, a, bt, p) {
    var m = moves(b, turn)
    if (!m.length || depth === 0) {
        var bb = b; if (m.length === 0) { /* terminal handled by sow */ }
        return evalB(bb, p) }
    var order = m.slice().sort(function (x, y) { return (x === store(turn) - 1 ? 0 : 1) - (y === store(turn) - 1 ? 0 : 1) })
    var best
    if (turn === p) { best = -1e9
        for (var i = 0; i < order.length; i++) {
            var r = sow(b, turn, order[i])
            var v = r.over ? (r.b[store(p)] - r.b[store(1 - p)]) * 100 : search(r.b, r.turn, depth - 1, a, bt, p)
            if (v > best) best = v; if (best > a) a = best; if (a >= bt) break }
    } else { best = 1e9
        for (var j = 0; j < order.length; j++) {
            var r2 = sow(b, turn, order[j])
            var v2 = r2.over ? (r2.b[store(p)] - r2.b[store(1 - p)]) * 100 : search(r2.b, r2.turn, depth - 1, a, bt, p)
            if (v2 < best) best = v2; if (best < bt) bt = best; if (a >= bt) break } }
    return best
}
function bestMove(b, turn, depth) {
    var m = moves(b, turn), best = m[0], bv = -1e9
    for (var i = 0; i < m.length; i++) {
        var r = sow(b, turn, m[i])
        var v = r.over ? (r.b[store(turn)] - r.b[store(1 - turn)]) * 100 : search(r.b, r.turn, depth - 1, -1e9, 1e9, turn)
        v += Math.random() * 0.01
        if (v > bv) { bv = v; best = m[i] } }
    return best
}

// ---- Hint: the pit the AI would sow for side 0 (you). { pit, why } ----
function hint(b) {
    var m = moves(b, 0); if (!m.length) return null
    var pit = bestMove(b, 0, 6), r = sow(b, 0, pit), why
    // t: "Finishes the game with you ahead"
    // t: "Ends in your store, so you go again"
    // t: "Captures %1 seeds"
    // t: "The best move after looking ahead"
    if (r.over && r.b[6] > r.b[13]) why = "Finishes the game with you ahead"
    else if (r.extra) why = "Ends in your store, so you go again"
    else if (r.cap) why = "Captures " + r.cap + " seeds"
    else why = "The best move after looking ahead"
    return { pit: pit, why: why }
}
if (typeof module !== "undefined") module.exports = { newBoard: newBoard, sow: sow, moves: moves, hint: hint }

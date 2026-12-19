.pragma library
// Sudoku generator and solution counter. Pure: no Qt, no root.

function shuffled(rand, a) { a = a.slice(); for (var i = a.length - 1; i > 0; i--) { var j = Math.floor((rand || Math.random)() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t } return a }
function count(g, limit) {                          // number of solutions, up to limit
    var best = -1, bestMask = 0, bestN = 10
    for (var i = 0; i < 81; i++) {
        if (g[i]) continue
        var r = Math.floor(i / 9), c = i % 9, br = r - r % 3, bc = c - c % 3, used = 0
        for (var k = 0; k < 9; k++) {
            used |= 1 << g[r * 9 + k]; used |= 1 << g[k * 9 + c]
            used |= 1 << g[(br + Math.floor(k / 3)) * 9 + bc + k % 3]
        }
        var mask = ~used & 0x3fe, n = 0
        for (var v = 1; v <= 9; v++) if (mask & (1 << v)) n++
        if (n === 0) return 0
        if (n < bestN) { bestN = n; best = i; bestMask = mask; if (n === 1) break }
    }
    if (best < 0) return 1
    var total = 0
    for (var v2 = 1; v2 <= 9 && total < limit; v2++) {
        if (!(bestMask & (1 << v2))) continue
        g[best] = v2; total += count(g, limit - total); g[best] = 0
    }
    return total
}
function generate(target, rand) {   // -> { sol, puz }: a full grid and a puzzle with about `target` givens and a unique solution
    var rows = [], cols = []
    var bands = shuffled(rand, [0, 1, 2]), stacks = shuffled(rand, [0, 1, 2])
    for (var b = 0; b < 3; b++) { var rr = shuffled(rand, [0, 1, 2]), cc = shuffled(rand, [0, 1, 2]); for (var k = 0; k < 3; k++) { rows.push(bands[b] * 3 + rr[k]); cols.push(stacks[b] * 3 + cc[k]) } }
    var digits = shuffled(rand, [1, 2, 3, 4, 5, 6, 7, 8, 9]), sol = []
    for (var r = 0; r < 9; r++) for (var c = 0; c < 9; c++) sol.push(digits[(3 * (rows[r] % 3) + Math.floor(rows[r] / 3) + cols[c]) % 9])
    var puz = sol.slice(), givens = 81, t0 = Date.now()
    var idx = []; for (var q = 0; q < 81; q++) idx.push(q)
    var order = shuffled(rand, idx)
    for (var i = 0; i < 81 && givens > target && Date.now() - t0 < 1500; i++) {
        var p = order[i], keep = puz[p]
        puz[p] = 0
        if (count(puz.slice(), 2) !== 1) puz[p] = keep; else givens--
    }
    return { sol: sol, puz: puz }
}

function solved(val, sol) { if (val.length !== 81) return false; for (var i = 0; i < 81; i++) if (val[i] !== sol[i]) return false; return true }

// Notes are one bitmask per cell (bit v = candidate v). Placing v in cell i drops v from its row, column and box.
function dropNotes(notes, i, v) {
    var a = notes.slice(), r = Math.floor(i / 9), c = i % 9, br = r - r % 3, bc = c - c % 3, m = ~(1 << v)
    a[i] = 0
    for (var k = 0; k < 9; k++) { a[r * 9 + k] &= m; a[k * 9 + c] &= m; a[(br + Math.floor(k / 3)) * 9 + bc + k % 3] &= m }
    return a
}

if (typeof module !== "undefined") module.exports = { shuffled: shuffled, count: count, generate: generate, solved: solved, dropNotes: dropNotes }

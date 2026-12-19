.pragma library
// Backgammon rules. pts[24]: + white (human), − black. White moves 23→0 and bears off below 0;
// black moves 0→23 and bears off above 23. bar/off are [white, black]. Moves {f, t, d}; f 24/-1 = bar, t -1/24 = off.
function start() {
    var p = []; for (var i = 0; i < 24; i++) p.push(0)
    p[23] = 2; p[12] = 5; p[7] = 3; p[5] = 5; p[0] = -2; p[11] = -5; p[16] = -3; p[18] = -5
    return { pts: p, bar: [0, 0], off: [0, 0] }
}
function clone(s) { return { pts: s.pts.slice(), bar: s.bar.slice(), off: s.off.slice() } }
function allHome(s, w) {
    if (s.bar[w ? 0 : 1]) return false
    for (var i = 0; i < 24; i++) { if (w && s.pts[i] > 0 && i > 5) return false; if (!w && s.pts[i] < 0 && i < 18) return false }
    return true
}
function single(s, w, d) {                 // all legal single moves with die d
    var out = [], sign = w ? 1 : -1
    function open(t) { return w ? s.pts[t] >= -1 : s.pts[t] <= 1 }
    if (s.bar[w ? 0 : 1]) { var t = w ? 24 - d : d - 1; if (open(t)) out.push({ f: w ? 24 : -1, t: t, d: d }); return out }
    var home = allHome(s, w)
    for (var f = 0; f < 24; f++) {
        if (s.pts[f] * sign <= 0) continue
        var to = w ? f - d : f + d
        if (to >= 0 && to < 24) { if (open(to)) out.push({ f: f, t: to, d: d }); continue }
        if (!home) continue
        var exact = w ? to === -1 : to === 24, highest = true
        if (!exact) { if (w) { for (var k = f + 1; k <= 5; k++) if (s.pts[k] > 0) highest = false } else { for (var k2 = f - 1; k2 >= 18; k2--) if (s.pts[k2] < 0) highest = false } }
        if (exact || highest) out.push({ f: f, t: w ? -1 : 24, d: d })
    }
    return out
}
function apply(s, w, m) {
    var n = clone(s), sign = w ? 1 : -1
    if (m.f === 24 || m.f === -1) n.bar[w ? 0 : 1]--; else n.pts[m.f] -= sign
    if (m.t === -1 || m.t === 24) { n.off[w ? 0 : 1]++; return n }
    if (n.pts[m.t] === -sign) { n.pts[m.t] = 0; n.bar[w ? 1 : 0]++ }
    n.pts[m.t] += sign
    return n
}
function sequences(s, w, dice) {           // all maximal sequences; each {moves, state}
    var res = [], best = 0
    function rec(st, left, moves) {
        var tried = false, seen = {}
        for (var i = 0; i < left.length; i++) {
            if (seen[left[i]]) continue; seen[left[i]] = 1
            var ms = single(st, w, left[i])
            for (var k = 0; k < ms.length; k++) {
                tried = true
                rec(apply(st, w, ms[k]), left.slice(0, i).concat(left.slice(i + 1)), moves.concat([ms[k]]))
            }
        }
        if (!tried) { if (moves.length > best) { best = moves.length; res = [] } if (moves.length === best) res.push({ moves: moves, state: st }) }
    }
    rec(s, dice, [])
    if (best === 1 && dice.length === 2 && dice[0] !== dice[1]) {      // must use the larger die if only one can be used
        var big = Math.max(dice[0], dice[1]), withBig = res.filter(function(r) { return r.moves[0].d === big })
        if (withBig.length) res = withBig
    }
    return res
}
function pips(s, w) { var t = 0; for (var i = 0; i < 24; i++) { if (w && s.pts[i] > 0) t += s.pts[i] * (i + 1); if (!w && s.pts[i] < 0) t += -s.pts[i] * (24 - i) } return t + s.bar[w ? 0 : 1] * 25 }
function evalBlack(s) {                    // higher is better for black
    var v = (pips(s, true) - pips(s, false)) + s.off[1] * 8 + s.bar[0] * 12
    for (var i = 0; i < 24; i++) {
        if (s.pts[i] <= -2) v += i >= 18 ? 6 : 3
        if (s.pts[i] === -1) { var danger = 0; for (var j = i + 1; j < 24 && j <= i + 11; j++) if (s.pts[j] > 0) danger++; if (s.bar[0]) danger++; v -= danger ? 4 + danger * 1.5 : 0 }
    }
    return v
}
function bestFor(s, dice) {
    var seqs = sequences(s, false, dice); if (!seqs.length || !seqs[0].moves.length) return []
    var best = seqs[0], bv = -1e9
    seqs.forEach(function(q) { var v = evalBlack(q.state) + Math.random() * 0.5; if (v > bv) { bv = v; best = q } })
    return best.moves
}
function winner(s) { return s.off[0] === 15 ? 1 : s.off[1] === 15 ? 2 : 0 }

// ---- Hint for white (you): the first move of the best full turn among seqs (= sequences(s, true, diceLeft)). { m: {f, t, d}, why } ----
function hint(s, seqs) {
    var best = null, bv = 1e9
    seqs.forEach(function(q) { if (!q.moves.length) return; var v = evalBlack(q.state); if (v < bv) { bv = v; best = q } })
    if (!best) return null
    var m = best.moves[0], after = apply(s, true, m), why
    if (after.bar[1] > s.bar[1]) why = "Hits a tablet checker and sends it to the bar"     // t: "Hits a tablet checker and sends it to the bar"
    else if (m.t === -1) why = "Bears a checker off"     // t: "Bears a checker off"
    else if (s.bar[0]) why = "Brings your checker back in from the bar"     // t: "Brings your checker back in from the bar"
    else if (after.pts[m.t] >= 2 && s.pts[m.t] === 1) why = "Makes a safe point"     // t: "Makes a safe point"
    else why = "Part of the best full turn"     // t: "Part of the best full turn"
    return { m: m, why: why }
}
if (typeof module !== "undefined") module.exports = { start: start, sequences: sequences, apply: apply, hint: hint }

.pragma library
// "No moves left" detection for the tableau solitaires. Pure: no Qt, no root.
// Each function takes the game's state (cards are {r: 1..13, s: 0..3, up?: bool}) plus options, runs a bounded
// breadth-first search over every legal move and reports { stuck, capped, states }:
//   stuck  - no reachable position makes progress (and the search was exhaustive)
//   capped - the search hit its budget; stuck is then always false (never a false alarm)
// Progress is defined per game (see each function). Positions are memoised by a canonical key (columns and
// cells are interchangeable, so they are sorted). Limits: o.cap states (default 4000), o.work successors (60000).
//
// Card ints: id = s * 13 + (r - 1); +64 while face down.
function rk(v) { return (v & 63) % 13 + 1 }
function su(v) { return Math.floor((v & 63) / 13) }
function isRed(v) { var s = su(v); return s === 1 || s === 2 }
function enc(c) { return c.s * 13 + c.r - 1 + (c.up === false ? 64 : 0) }
function encUp(c) { return c.s * 13 + c.r - 1 }            // stock/waste cards: face is irrelevant
function encDeck(a) { var out = []; for (var i = 0; i < a.length; i++) if (a[i]) out.push(encUp(a[i])); return out }
function encAll(a) { var out = []; for (var i = 0; i < a.length; i++) if (a[i]) out.push(enc(a[i])); return out }
function sum(a) { var t = 0; for (var i = 0; i < a.length; i++) t += a[i]; return t }
function tabKey(tb) { var k = []; for (var i = 0; i < tb.length; i++) k.push(tb[i].join(",")); k.sort(); return k.join("|") }
function sortedKey(a) { var k = a.slice(); k.sort(); return k.join("|") }
// card u goes onto v in an alternating-colour build-down column
function altOn(u, v) { return isRed(u) !== isRed(v) && rk(v) === rk(u) + 1 }

function explore(start, expand, keyOf, o) {
    var maxStates = (o && o.cap) || 4000, maxWork = (o && o.work) || 60000
    if (start.p) return { stuck: false, capped: false, states: 1 }
    var seen = {}, queue = [start], head = 0, work = 0, hit = false, cur = start, best = null, found = null
    seen[keyOf(start)] = true
    // emit(node, mv): mv describes the move that leads to node (see the mv helpers below). The first move of the
    // shortest path to progress is the hint; among progress moves at the root the lowest mv.pr wins.
    function emit(n, mv) {
        if (hit) return
        work++
        if (cur === start) {
            if (n.p) { if (!best || (mv.pr || 2) < (best.pr || 2)) best = mv; return }
            n.first = mv
        } else {
            if (n.p) { hit = true; found = cur.first; return }
            n.first = cur.first
        }
        var k = keyOf(n)
        if (seen[k]) return
        seen[k] = true
        queue.push(n)
    }
    while (head < queue.length) {
        if (queue.length > maxStates || work > maxWork) return { stuck: false, capped: true, states: queue.length }
        cur = queue[head]
        expand(cur, emit)
        queue[head++] = null
        if (best) return { stuck: false, capped: false, states: queue.length, move: best }
        if (hit) return { stuck: false, capped: false, states: queue.length, move: found }
    }
    return { stuck: true, capped: false, states: queue.length }
}
// Move descriptors (for hints): from {k:"tab",c,i}|{k:"waste"}|{k:"res"}|{k:"stock"}|{k:"cell",v}|{k:"found",f};
// to {k:"tab",c}|{k:"found",f}|{k:"cell"}|null; card = lead card id; onto = id of the card it lands on (-1 = empty
// column); flip = turns up a face-down card; pr = preference (0 foundation/completed run, 1 reveal, 2 other, 3 draw).
function mvTab(c, i, d, card, tgt, flip, pr) { return { from: { k: "tab", c: c, i: i }, to: { k: "tab", c: d }, card: card & 63, onto: tgt === undefined ? -1 : tgt & 63, flip: !!flip, pr: pr !== undefined ? pr : (flip ? 1 : 2) } }
function mvFound(from, f, card, flip) { return { from: from, to: { k: "found", f: f }, card: card & 63, onto: -1, flip: !!flip, pr: 0 } }
function mvTo(from, d, card, tgt) { return { from: from, to: { k: "tab", c: d }, card: card & 63, onto: tgt === undefined ? -1 : tgt & 63, flip: false, pr: 2 } }
function mvDraw(inner) { return { from: { k: "stock" }, to: null, card: -1, onto: -1, draw: true, then: inner || null, flip: false, pr: 3 } }
function last(a) { return a[a.length - 1] }
function viaDraw(q, mv) { return q > 0 ? mvDraw(mv) : mv }     // q > 0: the stock must be turned first

// The stock/waste cycle: every (stock, waste) arrangement reachable by drawing and recycling (unlimited redeals).
// The top of the stock is its last element; drawing moves `draw` cards onto the waste, the top of which is playable.
function cycle(st, wa, draw) {
    var out = [], seen = {}, S = st, W = wa
    for (;;) {
        var k = S.join(",") + "/" + W.join(",")
        if (seen[k]) break
        seen[k] = true
        out.push([S, W])
        var S2, W2
        if (S.length) { S2 = S.slice(); W2 = W.slice(); for (var n = 0; n < draw && S2.length; n++) W2.push(S2.pop()) }
        else if (W.length) { S2 = W.slice().reverse(); W2 = [] }
        else break
        S = S2; W = W2
    }
    return out
}
// one-card-at-a-time cycling is rotation-invariant, so rotate to the smallest card for a canonical key
function deckKey(S, W, draw) {
    if (draw !== 1) return S.join(",") + "/" + W.join(",")
    var L = W.concat(S.slice().reverse())
    if (!L.length) return ""
    var m = 0
    for (var i = 1; i < L.length; i++) if (L[i] < L[m]) m = i
    return L.slice(m).concat(L.slice(0, m)).join(",")
}
// remove n cards from the end of a column, turning up a newly exposed face-down card
function cut(col, n) {
    var c = col.slice(0, col.length - n), f = c.length > 0 && c[c.length - 1] >= 64
    if (f) c[c.length - 1] -= 64
    return { col: c, flip: f }
}
function firstEmpty(tb, d) {           // true if column d is empty and an earlier column is too (a duplicate target)
    if (tb[d].length) return false
    for (var e = 0; e < d; e++) if (!tb[e].length) return true
    return false
}

// ---------------------------------------------------------------------------------------------------------------
// Klondike. game {stock, waste, tab, found} (found[i] = suit i's pile), o {draw: 1|3, anyToEmpty}.
// Progress: a card reaches a foundation (net of foundation->tableau moves) or a face-down card is turned up.
function klondike(g, o) {
    var draw = o && o.draw === 3 ? 3 : 1, anyEmpty = !(o && o.anyToEmpty === false)
    var tb = [], down = 0, i, j
    for (i = 0; i < g.tab.length; i++) { tb.push(encAll(g.tab[i])); for (j = 0; j < tb[i].length; j++) if (tb[i][j] >= 64) down++ }
    var fd = g.found.map(function(f) { return f.length }), total = sum(fd)
    if (total >= 52) return { stuck: false, capped: false, states: 0 }
    var F0 = total, D0 = down
    function node(t, st, wa, f, tot, dn) { return { tb: t, st: st, wa: wa, fd: f, total: tot, down: dn, p: tot > F0 || dn < D0 } }
    function canTab(v, col) {
        var t = col[col.length - 1]
        if (t === undefined) return anyEmpty || rk(v) === 13
        return t < 64 && altOn(v, t)
    }
    function expand(s, emit) {
        var t = s.tb, c, d, k
        for (c = 0; c < t.length; c++) {
            var col = t[c], L = col.length
            if (!L) continue
            var top = col[L - 1], ts = su(top)
            if (s.fd[ts] === rk(top) - 1) {
                var p1 = cut(col, 1), t1 = t.slice(), f1 = s.fd.slice()
                t1[c] = p1.col; f1[ts]++
                emit(node(t1, s.st, s.wa, f1, s.total + 1, s.down - (p1.flip ? 1 : 0)), mvFound({ k: "tab", c: c, i: L - 1 }, ts, top, p1.flip))
            }
            for (k = L - 1; k >= 0 && col[k] < 64; k--) {
                if (k < L - 1 && !(altOn(col[k + 1], col[k]))) break
                var pc = null
                for (d = 0; d < t.length; d++) {
                    if (d === c || !canTab(col[k], t[d])) continue
                    if (!t[d].length && (k === 0 || firstEmpty(t, d))) continue
                    if (!pc) pc = cut(col, L - k)
                    var t2 = t.slice()
                    t2[c] = pc.col; t2[d] = t[d].concat(col.slice(k))
                    emit(node(t2, s.st, s.wa, s.fd, s.total, s.down - (pc.flip ? 1 : 0)), mvTab(c, k, d, col[k], last(t[d]), pc.flip))
                }
            }
        }
        for (k = 0; k < 4; k++) {
            if (s.fd[k] <= 0) continue
            var fv = k * 13 + s.fd[k] - 1
            for (d = 0; d < t.length; d++) {
                if (!canTab(fv, t[d]) || firstEmpty(t, d)) continue
                var t3 = t.slice(), f3 = s.fd.slice()
                t3[d] = t[d].concat([fv]); f3[k]--
                emit(node(t3, s.st, s.wa, f3, s.total - 1, s.down), mvTo({ k: "found", f: k }, d, fv, last(t[d])))
            }
        }
        var cfg = cycle(s.st, s.wa, draw)
        for (var q = 0; q < cfg.length; q++) {
            var S = cfg[q][0], W = cfg[q][1]
            if (!W.length) continue
            var x = W[W.length - 1], W2 = W.slice(0, -1), xs = su(x)
            if (s.fd[xs] === rk(x) - 1) { var f4 = s.fd.slice(); f4[xs]++; emit(node(t, S, W2, f4, s.total + 1, s.down), viaDraw(q, mvFound({ k: "waste" }, xs, x))) }
            for (d = 0; d < t.length; d++) {
                if (!canTab(x, t[d]) || firstEmpty(t, d)) continue
                var t4 = t.slice(); t4[d] = t[d].concat([x])
                emit(node(t4, S, W2, s.fd, s.total, s.down), viaDraw(q, mvTo({ k: "waste" }, d, x, last(t[d]))))
            }
        }
    }
    function keyOf(s) { return deckKey(s.st, s.wa, draw) + "#" + tabKey(s.tb) + "#" + s.fd.join(",") }
    return explore(node(tb, encDeck(g.stock), encDeck(g.waste), fd, total, down), expand, keyOf, o)
}

// ---------------------------------------------------------------------------------------------------------------
// Spider. game {tab, stock, done}. Progress: a deal becomes possible (stock left and no empty column), a run is
// completed and removed, or a face-down card is turned up.
function spider(g, o) {
    var tb = [], down = 0, i, j
    for (i = 0; i < g.tab.length; i++) { tb.push(encAll(g.tab[i])); for (j = 0; j < tb[i].length; j++) if (tb[i][j] >= 64) down++ }
    var stockN = g.stock.length
    if (g.done >= 8) return { stuck: false, capped: false, states: 0 }
    function dealable(t) { if (o && o.noDeal) return false; if (!stockN) return false; for (var c = 0; c < t.length; c++) if (!t[c].length) return false; return true }
    function node(t, prog) { return { tb: t, p: prog || dealable(t) } }
    function chain(u, v) { return su(u) === su(v) && rk(u) === rk(v) - 1 }     // u may sit directly on v
    function complete(col) {
        var L = col.length
        if (L < 13) return false
        for (var k = 0; k < 13; k++) { var v = col[L - 13 + k]; if (v >= 64 || rk(v) !== 13 - k || su(v) !== su(col[L - 13])) return false }
        return true
    }
    function expand(s, emit) {
        var t = s.tb
        for (var c = 0; c < t.length; c++) {
            var col = t[c], L = col.length
            for (var k = L - 1; k >= 0 && col[k] < 64; k--) {
                if (k < L - 1 && !chain(col[k + 1], col[k])) break
                var pc = null
                for (var d = 0; d < t.length; d++) {
                    if (d === c) continue
                    var dt = t[d][t[d].length - 1]
                    if (dt === undefined) { if (k === 0 || firstEmpty(t, d)) continue }
                    else if (rk(dt) !== rk(col[k]) + 1) continue
                    if (!pc) pc = cut(col, L - k)
                    var t2 = t.slice(), nd = t[d].concat(col.slice(k)), prog = pc.flip
                    t2[c] = pc.col
                    if (complete(nd)) {
                        nd = nd.slice(0, nd.length - 13); prog = true
                        if (nd.length && nd[nd.length - 1] >= 64) nd[nd.length - 1] -= 64
                    }
                    t2[d] = nd
                    emit(node(t2, prog), mvTab(c, k, d, col[k], last(t[d]), pc.flip, prog && !pc.flip ? 0 : pc.flip ? 1 : (dt !== undefined && su(dt) === su(col[k])) ? 2 : 2.5))
                }
            }
        }
    }
    return explore(node(tb, false), expand, function(s) { return tabKey(s.tb) }, o)
}

// ---------------------------------------------------------------------------------------------------------------
// FreeCell. game {tab, cells (nulls allowed), found}. Progress: a card reaches a foundation.
function freecell(g, o) {
    var tb = g.tab.map(encAll), cells = encAll(g.cells), fd = g.found.map(function(f) { return f.length }), total = sum(fd)
    if (total >= 52) return { stuck: false, capped: false, states: 0 }
    var F0 = total
    function node(t, ce, f, tot) { ce.sort(function(a, b) { return a - b }); return { tb: t, ce: ce, fd: f, total: tot, p: tot > F0 } }
    function expand(s, emit) {
        var t = s.tb, c, d, k, ce = s.ce, free = 4 - ce.length, empties = 0
        for (c = 0; c < t.length; c++) if (!t[c].length) empties++
        for (c = 0; c < t.length; c++) {
            var col = t[c], L = col.length
            if (!L) continue
            var top = col[L - 1], ts = su(top)
            if (s.fd[ts] === rk(top) - 1) { var t1 = t.slice(), f1 = s.fd.slice(); t1[c] = col.slice(0, -1); f1[ts]++; emit(node(t1, ce, f1, s.total + 1), mvFound({ k: "tab", c: c, i: L - 1 }, ts, top)) }
            if (free > 0) { var t5 = t.slice(); t5[c] = col.slice(0, -1); emit(node(t5, ce.concat([top]), s.fd, s.total), { from: { k: "tab", c: c, i: L - 1 }, to: { k: "cell" }, card: top & 63, onto: -1, flip: false, pr: 2 }) }
            for (k = L - 1; k >= 0; k--) {
                if (k < L - 1 && !altOn(col[k + 1], col[k])) break
                for (d = 0; d < t.length; d++) {
                    if (d === c) continue
                    var dt = t[d][t[d].length - 1]
                    if (dt === undefined) { if (k === 0 || firstEmpty(t, d)) continue }
                    else if (!altOn(col[k], dt)) continue
                    var room = (free + 1) * Math.pow(2, Math.max(0, empties - (dt === undefined ? 1 : 0)))
                    if (L - k > room) continue
                    var t2 = t.slice(); t2[c] = col.slice(0, k); t2[d] = t[d].concat(col.slice(k))
                    emit(node(t2, ce, s.fd, s.total), mvTab(c, k, d, col[k], dt, false, 2))
                }
            }
        }
        for (k = 0; k < ce.length; k++) {
            var v = ce[k], rest = ce.slice(0, k).concat(ce.slice(k + 1)), vs = su(v)
            if (s.fd[vs] === rk(v) - 1) { var f2 = s.fd.slice(); f2[vs]++; emit(node(t, rest, f2, s.total + 1), mvFound({ k: "cell", v: v }, vs, v)) }
            for (d = 0; d < t.length; d++) {
                var dt2 = t[d][t[d].length - 1]
                if (dt2 === undefined ? firstEmpty(t, d) : !altOn(v, dt2)) continue
                var t3 = t.slice(); t3[d] = t[d].concat([v])
                emit(node(t3, rest, s.fd, s.total), mvTo({ k: "cell", v: v }, d, v, dt2))
            }
        }
    }
    function keyOf(s) { return tabKey(s.tb) + "#" + s.ce.join(",") + "#" + s.fd.join(",") }
    return explore(node(tb, cells, fd, total), expand, keyOf, o)
}

// ---------------------------------------------------------------------------------------------------------------
// Yukon. game {tab, found}. No stock; only a King (with its run) fills an empty column. Progress: a card reaches
// a foundation or a face-down card is turned up. (Yukon has no foundation->tableau move.)
function yukon(g, o) {
    var tb = [], down = 0, i, j
    for (i = 0; i < g.tab.length; i++) { tb.push(encAll(g.tab[i])); for (j = 0; j < tb[i].length; j++) if (tb[i][j] >= 64) down++ }
    var fd = g.found.map(function(f) { return f.length }), total = sum(fd)
    if (total >= 52) return { stuck: false, capped: false, states: 0 }
    var F0 = total, D0 = down
    function node(t, f, tot, dn) { return { tb: t, fd: f, total: tot, down: dn, p: tot > F0 || dn < D0 } }
    function expand(s, emit) {
        var t = s.tb
        for (var c = 0; c < t.length; c++) {
            var col = t[c], L = col.length
            if (!L) continue
            var top = col[L - 1], ts = su(top)
            if (top < 64 && s.fd[ts] === rk(top) - 1) {
                var p1 = cut(col, 1), t1 = t.slice(), f1 = s.fd.slice()
                t1[c] = p1.col; f1[ts]++
                emit(node(t1, f1, s.total + 1, s.down - (p1.flip ? 1 : 0)), mvFound({ k: "tab", c: c, i: L - 1 }, ts, top, p1.flip))
            }
            for (var k = L - 1; k >= 0 && col[k] < 64; k--) {
                var pc = null
                for (var d = 0; d < t.length; d++) {
                    if (d === c) continue
                    var dt = t[d][t[d].length - 1]
                    if (dt === undefined) { if (rk(col[k]) !== 13 || k === 0 || firstEmpty(t, d)) continue }
                    else if (!altOn(col[k], dt)) continue
                    if (!pc) pc = cut(col, L - k)
                    var t2 = t.slice(); t2[c] = pc.col; t2[d] = t[d].concat(col.slice(k))
                    emit(node(t2, s.fd, s.total, s.down - (pc.flip ? 1 : 0)), mvTab(c, k, d, col[k], dt, pc.flip))
                }
            }
        }
    }
    return explore(node(tb, fd, total, down), expand, function(s) { return tabKey(s.tb) + "#" + s.fd.join(",") }, o)
}

// ---------------------------------------------------------------------------------------------------------------
// Canfield. game {res, stock, waste, found (piles of cards), tab, base}. Reserve top, waste top and column runs
// play; any card may fill an empty column; unlimited redeals one card at a time; foundations start at the base
// rank and wrap King to Ace. Progress: a card reaches a foundation or the reserve shrinks.
function canfield(g, o) {
    var tb = g.tab.map(encAll), res = encAll(g.res), base = g.base
    var piles = g.found.map(function(f) { return f.length ? [encUp(f[f.length - 1]), f.length] : [-1, 0] })
    var total = 0
    for (var i = 0; i < piles.length; i++) total += piles[i][1]
    if (total >= 52) return { stuck: false, capped: false, states: 0 }
    var F0 = total, R0 = res.length
    function node(t, r, st, wa, pl, tot) { return { tb: t, res: r, st: st, wa: wa, pl: pl, total: tot, p: tot > F0 || r.length < R0 } }
    function nextRank(r) { return r === 13 ? 1 : r + 1 }
    function fits(v, pile) {
        if (!pile[1]) return rk(v) === base
        return pile[1] < 13 && su(v) === su(pile[0]) && rk(v) === nextRank(rk(pile[0]))
    }
    function canTab(v, col) { var t = col[col.length - 1]; return t === undefined || altOn(v, t) }
    // every way to put card v on a foundation: returns the new pile list or null
    var lastF = 0
    function toFound(pl, v) {
        for (var f = 0; f < pl.length; f++) if (fits(v, pl[f])) { var n = pl.slice(); n[f] = [v, pl[f][1] + 1]; lastF = f; return n }
        return null
    }

    function expand(s, emit) {
        var t = s.tb, c, d, k, f
        if (s.res.length) {
            var rv = s.res[s.res.length - 1], r2 = s.res.slice(0, -1), pl = toFound(s.pl, rv)
            if (pl) emit(node(t, r2, s.st, s.wa, pl, s.total + 1), mvFound({ k: "res" }, lastF, rv))
            for (d = 0; d < t.length; d++) {
                if (!canTab(rv, t[d]) || firstEmpty(t, d)) continue
                var t0 = t.slice(); t0[d] = t[d].concat([rv])
                emit(node(t0, r2, s.st, s.wa, s.pl, s.total), mvTo({ k: "res" }, d, rv, last(t[d])))
            }
        }
        for (c = 0; c < t.length; c++) {
            var col = t[c], L = col.length
            if (!L) continue
            var pf = toFound(s.pl, col[L - 1])
            if (pf) { var t1 = t.slice(); t1[c] = col.slice(0, -1); emit(node(t1, s.res, s.st, s.wa, pf, s.total + 1), mvFound({ k: "tab", c: c, i: L - 1 }, lastF, col[L - 1])) }
            for (k = L - 1; k >= 0; k--) {
                if (k < L - 1 && !altOn(col[k + 1], col[k])) break
                for (d = 0; d < t.length; d++) {
                    if (d === c || !canTab(col[k], t[d])) continue
                    if (!t[d].length && (k === 0 || firstEmpty(t, d))) continue
                    var t2 = t.slice(); t2[c] = col.slice(0, k); t2[d] = t[d].concat(col.slice(k))
                    emit(node(t2, s.res, s.st, s.wa, s.pl, s.total), mvTab(c, k, d, col[k], last(t[d]), false, 2))
                }
            }
        }
        var cfg = cycle(s.st, s.wa, 1)
        for (var q = 0; q < cfg.length; q++) {
            var S = cfg[q][0], W = cfg[q][1]
            if (!W.length) continue
            var x = W[W.length - 1], W2 = W.slice(0, -1), px = toFound(s.pl, x)
            if (px) emit(node(t, s.res, S, W2, px, s.total + 1), viaDraw(q, mvFound({ k: "waste" }, lastF, x)))
            for (d = 0; d < t.length; d++) {
                if (!canTab(x, t[d]) || firstEmpty(t, d)) continue
                var t4 = t.slice(); t4[d] = t[d].concat([x])
                emit(node(t4, s.res, S, W2, s.pl, s.total), viaDraw(q, mvTo({ k: "waste" }, d, x, last(t[d]))))
            }
        }
    }
    function keyOf(s) {
        var pk = s.pl.map(function(p) { return p[0] + ":" + p[1] })
        return deckKey(s.st, s.wa, 1) + "#" + s.res.join(",") + "#" + tabKey(s.tb) + "#" + sortedKey(pk)
    }
    return explore(node(tb, res, encDeck(g.stock), encDeck(g.waste), piles, total), expand, keyOf, o)
}

// ---------------------------------------------------------------------------------------------------------------
// Forty Thieves. game {tab, stock, waste, found (8 piles)}. Single cards move; columns build down by suit; any card
// fills an empty column; the stock is turned one card at a time with no redeal. Progress: a card reaches a foundation.
function fortyThieves(g, o) {
    var tb = g.tab.map(encAll)
    var piles = g.found.map(function(f) { return f.length ? [encUp(f[f.length - 1]), f.length] : [-1, 0] })
    var total = 0
    for (var i = 0; i < piles.length; i++) total += piles[i][1]
    if (total >= 104) return { stuck: false, capped: false, states: 0 }
    var F0 = total
    function node(t, st, wa, pl, tot) { return { tb: t, st: st, wa: wa, pl: pl, total: tot, p: tot > F0 } }
    function fits(v, pile) { return pile[1] ? (su(v) === su(pile[0]) && rk(v) === rk(pile[0]) + 1) : rk(v) === 1 }
    function canTab(v, col) { var t = col[col.length - 1]; return t === undefined || (su(v) === su(t) && rk(v) === rk(t) - 1) }
    var lastF = 0
    function toFound(pl, v) {
        for (var f = 0; f < pl.length; f++) if (fits(v, pl[f])) { var n = pl.slice(); n[f] = [v, pl[f][1] + 1]; lastF = f; return n }
        return null
    }

    function expand(s, emit) {
        var t = s.tb, c, d
        for (c = 0; c < t.length; c++) {
            var col = t[c], L = col.length
            if (!L) continue
            var top = col[L - 1], pf = toFound(s.pl, top)
            if (pf) { var t1 = t.slice(); t1[c] = col.slice(0, -1); emit(node(t1, s.st, s.wa, pf, s.total + 1), mvFound({ k: "tab", c: c, i: L - 1 }, lastF, top)) }
            for (d = 0; d < t.length; d++) {
                if (d === c || !canTab(top, t[d])) continue
                if (!t[d].length && (L === 1 || firstEmpty(t, d))) continue
                var t2 = t.slice(); t2[c] = col.slice(0, -1); t2[d] = t[d].concat([top])
                emit(node(t2, s.st, s.wa, s.pl, s.total), mvTab(c, L - 1, d, top, last(t[d]), false, 2))
            }
        }
        if (s.wa.length) {
            var x = s.wa[s.wa.length - 1], W2 = s.wa.slice(0, -1), px = toFound(s.pl, x)
            if (px) emit(node(t, s.st, W2, px, s.total + 1), mvFound({ k: "waste" }, lastF, x))
            for (d = 0; d < t.length; d++) {
                if (!canTab(x, t[d]) || firstEmpty(t, d)) continue
                var t4 = t.slice(); t4[d] = t[d].concat([x])
                emit(node(t4, s.st, W2, s.pl, s.total), mvTo({ k: "waste" }, d, x, last(t[d])))
            }
        }
        if (s.st.length) emit(node(t, s.st.slice(0, -1), s.wa.concat([s.st[s.st.length - 1]]), s.pl, s.total), mvDraw())
    }
    function keyOf(s) {
        var pk = s.pl.map(function(p) { return p[0] + ":" + p[1] })
        return s.st.length + "/" + s.wa.join(",") + "#" + tabKey(s.tb) + "#" + sortedKey(pk)
    }
    return explore(node(tb, encDeck(g.stock), encDeck(g.waste), piles, total), expand, keyOf, o)
}

// ---------------------------------------------------------------------------------------------------------------
// Baker's Dozen. game {tab, found (by suit)}. Only top cards move, onto a pile whose top is one rank higher (any
// suit; never onto an empty pile). Progress: a card reaches a foundation.
function bakersDozen(g, o) {
    var tb = g.tab.map(encAll), fd = g.found.map(function(f) { return f.length }), total = sum(fd)
    if (total >= 52) return { stuck: false, capped: false, states: 0 }
    var F0 = total
    function node(t, f, tot) { return { tb: t, fd: f, total: tot, p: tot > F0 } }
    function expand(s, emit) {
        var t = s.tb
        for (var c = 0; c < t.length; c++) {
            var col = t[c], L = col.length
            if (!L) continue
            var top = col[L - 1], ts = su(top)
            if (s.fd[ts] === rk(top) - 1) { var t1 = t.slice(), f1 = s.fd.slice(); t1[c] = col.slice(0, -1); f1[ts]++; emit(node(t1, f1, s.total + 1), mvFound({ k: "tab", c: c, i: L - 1 }, ts, top)) }
            for (var d = 0; d < t.length; d++) {
                if (d === c || !t[d].length || rk(t[d][t[d].length - 1]) !== rk(top) + 1) continue
                var t2 = t.slice(); t2[c] = col.slice(0, -1); t2[d] = t[d].concat([top])
                emit(node(t2, s.fd, s.total), mvTab(c, L - 1, d, top, last(t[d]), false, 2))
            }
        }
    }
    return explore(node(tb, fd, total), expand, function(s) { return tabKey(s.tb) + "#" + s.fd.join(",") }, o)
}

// ---------------------------------------------------------------------------------------------------------------
// Hints. hint(game, g, o) -> { mv, text }: mv is the move to make (a descriptor, see above) or null when there is
// none, text is one plain-English line. game: "klondike" | "spider" | "freecell" | "yukon" | "canfield" |
// "fortyThieves" | "bakersDozen"; g and o are what the game's stuck function takes.
var RANKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"], SUITS = ["♠", "♥", "♦", "♣"]
function cardName(id) { return RANKS[rk(id) - 1] + SUITS[su(id)] }
function describe(mv) {
    if (!mv) return ""
    if (mv.deal) return "Deal a new row from the stock"
    if (mv.draw) return mv.then && mv.then.card >= 0 ? "Turn over the stock: then the " + cardName(mv.then.card) + " can be played" : "Draw from the stock"
    var t = "Move the " + cardName(mv.card)
    if (mv.from.k === "waste") t += " from the waste"
    else if (mv.from.k === "res") t += " from the reserve"
    if (!mv.to) return t
    if (mv.to.k === "found") t += " to the foundation"
    else if (mv.to.k === "cell") t += " to a free cell"
    else t += mv.onto >= 0 ? " onto the " + cardName(mv.onto) : " to an empty column"
    if (mv.flip) t += " and turn up a card"
    return t
}
var NONE = "No hint: no clear next step. Try Undo or a different order.", STUCK = "No moves left that get you anywhere. Undo or deal again."
function hint(game, g, o) {
    var r, fb = null
    if (game === "spider") {
        var open = true
        for (var c = 0; c < g.tab.length; c++) if (!g.tab[c].length) open = false
        r = spider(g, { noDeal: true })
        if (!r.move && g.stock.length && open) return { mv: { deal: true, draw: true, from: { k: "stock" }, to: null, card: -1, pr: 3 }, text: describe({ deal: true }) }
        if (!r.move && !(g.stock.length && !open)) return { mv: null, text: r.stuck ? STUCK : NONE }
        if (!r.move) r = spider(g, o)
    } else {
        var fn = { klondike: klondike, freecell: freecell, yukon: yukon, canfield: canfield, fortyThieves: fortyThieves, bakersDozen: bakersDozen }[game]
        r = fn(g, o)
        if (!r.move && !r.stuck && g.stock && (g.stock.length || (g.waste && g.waste.length && game !== "fortyThieves"))) fb = mvDraw()
    }
    var mv = r.move || fb
    if (mv) return { mv: mv, text: describe(mv) }
    return { mv: null, text: r.stuck ? STUCK : NONE }
}

if (typeof module !== "undefined") module.exports = { klondike: klondike, spider: spider, freecell: freecell, yukon: yukon, canfield: canfield, fortyThieves: fortyThieves, bakersDozen: bakersDozen, explore: explore, cycle: cycle, hint: hint, describe: describe, cardName: cardName }

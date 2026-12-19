.pragma library
// "Tessera" - a word-tile game for tablets (an original board and tile set, not any published layout).
// Each tablet has a private rack of 7 letters. The host keeps the bag, the board and the scores, and checks
// every play against the ENABLE public-domain word list (see words/enable1.txt).
// Pure: no Qt, no root.

var SIZE = 15
var CENTRE = 7
var RACK = 7
var BINGO = 15            // bonus when a play uses the whole rack

// Our own letter values (vowels are worth 2 here).
var VALUE = { a: 2, b: 2, c: 2, d: 1, e: 2, f: 3, g: 1, h: 3, i: 2, j: 6, k: 4, l: 1, m: 2, n: 1, o: 2, p: 2,
    q: 8, r: 1, s: 1, t: 1, u: 2, v: 4, w: 3, x: 7, y: 3, z: 6 }

// Our own bag: how many tiles of each letter (100 in all).
var BAG_COUNTS = { a: 9, b: 2, c: 2, d: 4, e: 14, f: 2, g: 3, h: 2, i: 9, j: 1, k: 1, l: 4, m: 2, n: 6, o: 8, p: 2,
    q: 1, r: 6, s: 4, t: 6, u: 4, v: 2, w: 2, x: 1, y: 2, z: 1 }

// Premium squares on our own layout: word x3 at the eight points on the middle lines, word x2 on both diagonals,
// letter x2 on a scattered pattern. The centre is a word x2.
var WORD3 = { "0,4": 1, "0,10": 1, "4,0": 1, "10,0": 1, "4,14": 1, "10,14": 1, "14,4": 1, "14,10": 1 }
function premium(r, c) {
    var key = r + "," + c
    if (WORD3[key]) return { w: 3, l: 1 }
    if (r === c || r + c === 14) return { w: 2, l: 1 }
    if ((r * 3 + c * 5) % 13 === 0) return { w: 1, l: 2 }
    return { w: 1, l: 1 }
}

function shuffled(rand, a) {
    var r = rand || Math.random, b = a.slice()
    for (var i = b.length - 1; i > 0; i--) { var j = Math.floor(r() * (i + 1)); var t = b[i]; b[i] = b[j]; b[j] = t }
    return b
}

function bagOf() {
    var bag = []
    Object.keys(BAG_COUNTS).forEach(function (l) { for (var i = 0; i < BAG_COUNTS[l]; i++) bag.push(l) })
    return bag
}

// Word list text (one word per line) -> lookup object. Only plain a-z words of 2+ letters are kept.
function dictFromText(text) {
    var d = Object.create(null), lines = String(text).split("\n")
    for (var i = 0; i < lines.length; i++) {
        var w = lines[i].trim().toLowerCase()
        if (w.length >= 2 && /^[a-z]+$/.test(w)) d[w] = true
    }
    return d
}

function create(ids, rand) {
    var bag = shuffled(rand, bagOf()), rack = {}, scores = {}
    ids.forEach(function (id) { rack[id] = bag.splice(0, RACK); scores[id] = 0 })
    var board = []
    for (var i = 0; i < SIZE * SIZE; i++) board.push("")
    return { order: ids.slice(), board: board, bag: bag, rack: rack, scores: scores, turn: ids[0],
        passes: 0, over: false, winner: null, moves: 0, lastPlay: null }
}

function at(state, r, c) { return state.board[r * SIZE + c] }
function inside(r, c) { return r >= 0 && c >= 0 && r < SIZE && c < SIZE }

// Count letters in a rack: {a: 2, ...}
function countOf(list) { var o = {}; list.forEach(function (l) { o[l] = (o[l] || 0) + 1 }); return o }

// Check a play without changing the state. tiles: [{r, c, l}] with l a letter a-z.
// Returns { ok, error, words: [{w, score}], score, bingo }.
function check(state, id, tiles, dict) {
    // t: "The game is over."
    if (state.over) return { ok: false, error: "The game is over." }
    // t: "It is not your turn."
    if (state.turn !== id) return { ok: false, error: "It is not your turn." }
    // t: "Place at least one tile."
    if (!tiles || !tiles.length) return { ok: false, error: "Place at least one tile." }
    var need = countOf(state.rack[id] || [])
    var used = {}
    for (var k = 0; k < tiles.length; k++) {
        var t = tiles[k]
        // t: "Off the board."
        if (!inside(t.r, t.c)) return { ok: false, error: "Off the board." }
        // t: "That square is taken."
        if (at(state, t.r, t.c)) return { ok: false, error: "That square is taken." }
        // t: "Only letters can be placed."
        if (typeof t.l !== "string" || !Object.prototype.hasOwnProperty.call(VALUE, t.l)) return { ok: false, error: "Only letters can be placed." }
        used[t.l] = (used[t.l] || 0) + 1
        // t: "You do not have that letter."
        if (used[t.l] > (need[t.l] || 0)) return { ok: false, error: "You do not have that letter." }
    }
    var placed = {}
    tiles.forEach(function (t) { placed[t.r * SIZE + t.c] = t.l })
    var sameRow = tiles.every(function (t) { return t.r === tiles[0].r })
    var sameCol = tiles.every(function (t) { return t.c === tiles[0].c })
    // t: "Tiles must be in one row or one column."
    if (!sameRow && !sameCol) return { ok: false, error: "Tiles must be in one row or one column." }
    // t: "Two tiles on one square."
    if (tiles.length > 1 && Object.keys(placed).length !== tiles.length) return { ok: false, error: "Two tiles on one square." }

    var dr = sameRow ? 0 : 1, dc = sameRow ? 1 : 0
    var lo = Math.min.apply(null, tiles.map(function (t) { return sameRow ? t.c : t.r }))
    var hi = Math.max.apply(null, tiles.map(function (t) { return sameRow ? t.c : t.r }))
    var base = sameRow ? tiles[0].r : tiles[0].c
    // The main line: from the start to the end, every square between must be filled (with tiles or board letters).
    function cellAt(line, pos, rowLine) { return rowLine ? { r: line, c: pos } : { r: pos, c: line } }
    for (var p = lo; p <= hi; p++) {
        var cell = cellAt(base, p, sameRow)
        if (!placed[cell.r * SIZE + cell.c] && !at(state, cell.r, cell.c))
            // t: "Leave no gaps between your tiles."
            return { ok: false, error: "Leave no gaps between your tiles." }
    }
    // Does the play touch the word already on the board? (the first play must cover the centre)
    var empty = state.board.every(function (x) { return !x })
    var touches = false
    if (empty) {
        touches = !!placed[CENTRE * SIZE + CENTRE]
        // t: "The first word must cover the centre square."
        if (!touches) return { ok: false, error: "The first word must cover the centre square." }
    } else {
        tiles.forEach(function (t) {
            [[1, 0], [-1, 0], [0, 1], [0, -1]].forEach(function (d) {
                var r = t.r + d[0], c = t.c + d[1]
                if (inside(r, c) && at(state, r, c)) touches = true
            })
        })
        // t: "Join your word to the letters on the board."
        if (!touches) return { ok: false, error: "Join your word to the letters on the board." }
    }

    // Build a word through a start square, along (ddr, ddc). Returns the list of cells.
    function wordCells(r, c, ddr, ddc) {
        var sr = r, sc = c
        while (inside(sr - ddr, sc - ddc) && (placed[(sr - ddr) * SIZE + (sc - ddc)] || at(state, sr - ddr, sc - ddc))) { sr -= ddr; sc -= ddc }
        var cells = []
        var cr = sr, cc = sc
        while (inside(cr, cc) && (placed[cr * SIZE + cc] || at(state, cr, cc))) { cells.push({ r: cr, c: cc }); cr += ddr; cc += ddc }
        return cells
    }
    function letterOf(cell) { return placed[cell.r * SIZE + cell.c] || at(state, cell.r, cell.c) }
    function scoreWord(cells) {
        var sum = 0, wm = 1
        cells.forEach(function (cell) {
            var fresh = !!placed[cell.r * SIZE + cell.c]
            var l = letterOf(cell), v = VALUE[l]
            if (fresh) { var pm = premium(cell.r, cell.c); v *= pm.l; wm *= pm.w }
            sum += v
        })
        return sum * wm
    }

    var words = []
    var mainCells = wordCells(tiles[0].r, tiles[0].c, dr, dc)
    if (mainCells.length >= 2) {
        var mw = mainCells.map(letterOf).join("")
        // t: "\"%1\" is not in the word list."
        if (!dict[mw]) return { ok: false, error: "\"" + mw.toUpperCase() + "\" is not in the word list." }
        words.push({ w: mw, score: scoreWord(mainCells) })
    }
    tiles.forEach(function (t) {
        var cross = wordCells(t.r, t.c, dc, dr)
        if (cross.length >= 2) {
            var cw = cross.map(letterOf).join("")
            if (!dict[cw]) return
            words.push({ w: cw, score: scoreWord(cross) })
        }
    })
    // A cross word that is not valid is an error, not a silent skip: check again strictly.
    for (var q = 0; q < tiles.length; q++) {
        var cc2 = wordCells(tiles[q].r, tiles[q].c, dc, dr)
        if (cc2.length >= 2 && !dict[cc2.map(letterOf).join("")])
            return { ok: false, error: "\"" + cc2.map(letterOf).join("").toUpperCase() + "\" is not in the word list." }
    }
    // t: "Make a word of at least two letters."
    if (!words.length) return { ok: false, error: "Make a word of at least two letters." }
    var total = words.reduce(function (s, w) { return s + w.score }, 0)
    var bingo = tiles.length === RACK
    if (bingo) total += BINGO
    return { ok: true, words: words, score: total, bingo: bingo, tiles: tiles.map(function (t) { return { r: t.r, c: t.c, l: t.l } }) }
}

function nextTurn(state) {
    var i = state.order.indexOf(state.turn)
    state.turn = state.order[(i + 1) % state.order.length]
}

// Play tiles (checked first). Draws new tiles from the bag. Returns the check result.
function play(state, id, tiles, dict) {
    var res = check(state, id, tiles, dict)
    if (!res.ok) return res
    var rack = state.rack[id].slice()
    res.tiles.forEach(function (t) {
        state.board[t.r * SIZE + t.c] = t.l
        rack.splice(rack.indexOf(t.l), 1)
    })
    var drawn = state.bag.splice(0, RACK - rack.length)
    state.rack[id] = rack.concat(drawn)
    state.scores[id] += res.score
    state.passes = 0
    state.moves += 1
    state.lastPlay = { by: id, words: res.words.map(function (w) { return w.w }), score: res.score, bingo: res.bingo }
    finishIfDone(state, id)
    if (!state.over) nextTurn(state)
    return res
}

// Pass the turn. Six passes in a row end the game.
function pass(state, id) {
    if (state.over) return { ok: false, error: "The game is over." }
    if (state.turn !== id) return { ok: false, error: "It is not your turn." }
    state.passes += 1
    state.moves += 1
    state.lastPlay = { by: id, words: [], score: 0, passed: true }
    if (state.passes >= 6) { endGame(state); return { ok: true } }
    nextTurn(state)
    return { ok: true }
}

function finishIfDone(state, id) {
    if (state.bag.length === 0 && state.rack[id].length === 0) endGame(state, id)
}

// Each player loses the value of the tiles left on their rack; the player who went out gets it all.
function endGame(state, finisher) {
    var left = 0
    state.order.forEach(function (p) {
        var v = (state.rack[p] || []).reduce(function (s, l) { return s + VALUE[l] }, 0)
        if (p !== finisher) { state.scores[p] -= v; left += v }
    })
    if (finisher) state.scores[finisher] += left
    state.over = true
    var best = null
    state.order.forEach(function (p) { if (best === null || state.scores[p] > state.scores[best]) best = p })
    var top = state.order.filter(function (p) { return state.scores[p] === state.scores[best] })
    state.winner = top.length === 1 ? best : "tie"
}

function publicView(state) {
    return { board: state.board.slice(), order: state.order.slice(), scores: Object.assign({}, state.scores),
        turn: state.turn, bagLeft: state.bag.length, over: state.over, winner: state.winner,
        lastPlay: state.lastPlay, rackSizes: Object.keys(state.rack).reduce(function (o, k) { o[k] = state.rack[k].length; return o }, {}) }
}

function rackOf(state, id) { return (state.rack[id] || []).slice() }

if (typeof module !== "undefined") module.exports = {
    SIZE: SIZE, CENTRE: CENTRE, VALUE: VALUE, BAG_COUNTS: BAG_COUNTS, premium: premium, dictFromText: dictFromText,
    create: create, check: check, play: play, pass: pass, publicView: publicView, rackOf: rackOf, bagOf: bagOf
}

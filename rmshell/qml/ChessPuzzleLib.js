.pragma library
// Puzzle logic for the Chess Puzzles app. No QML references. Move generation comes from Chess.js,
// passed in as `Ch` wherever a position has to be played forward.
// Squares use Chess.js indexes: 0 is a8, 7 is h8, 56 is a1, 63 is h1.
var FILES = "abcdefgh"
var START_RATING = 1200
var K = 32
var LABEL = {
    mateIn1: "Mate in 1", mateIn2: "Mate in 2", mateIn3: "Mate in 3", mateIn4: "Mate in 4", mateIn5: "Mate in 5",   // t: "Mate in 1"  // t: "Mate in 2"  // t: "Mate in 3"  // t: "Mate in 4"  // t: "Mate in 5"
    backRankMate: "Back-rank mate", smotheredMate: "Smothered mate", fork: "Fork", pin: "Pin", skewer: "Skewer",   // t: "Back-rank mate"  // t: "Smothered mate"  // t: "Fork"  // t: "Pin"  // t: "Skewer"
    discoveredAttack: "Discovered attack", doubleCheck: "Double check", hangingPiece: "Hanging piece",   // t: "Discovered attack"  // t: "Double check"  // t: "Hanging piece"
    sacrifice: "Sacrifice", deflection: "Deflection", attraction: "Attraction", trappedPiece: "Trapped piece",   // t: "Sacrifice"  // t: "Deflection"  // t: "Attraction"  // t: "Trapped piece"
    promotion: "Promotion", endgame: "Endgame", castling: "Castling", enPassant: "En passant",   // t: "Promotion"  // t: "Endgame"  // t: "Castling"  // t: "En passant"
    quietMove: "Quiet move", advantage: "Advantage", crushing: "Crushing", short: "Short", long: "Long"   // t: "Quiet move"  // t: "Advantage"  // t: "Crushing"  // t: "Short"  // t: "Long"
}
// Order of the theme list on the picker (keep in step with the selection in scripts/build-chess-puzzles.sh).
var THEME_ORDER = ["mateIn1", "mateIn2", "mateIn3", "backRankMate", "smotheredMate", "fork", "pin", "skewer",
    "discoveredAttack", "doubleCheck", "hangingPiece", "sacrifice", "deflection", "attraction", "trappedPiece",
    "promotion", "endgame", "castling", "enPassant", "quietMove"]

function sq(i) { return FILES[i & 7] + (8 - (i >> 3)) }
function sqIndex(name) { return FILES.indexOf(name[0]) + (8 - Number(name[1])) * 8 }
function parseUci(u) { return { f: sqIndex(u.slice(0, 2)), t: sqIndex(u.slice(2, 4)), promo: u.length > 4 ? u[4] : "" } }
function uciOf(f, t, promo) { return sq(f) + sq(t) + (promo || "") }
function themeLabel(key) { return LABEL[key] || key }
function hasTheme(row, key) { return (" " + row[3] + " ").indexOf(" " + key + " ") >= 0 }

// FEN to the state used by Chess.js: { b, w, c, ep }.
function parseFen(fen) {
    var parts = fen.split(" "), rows = parts[0].split("/"), b = []
    for (var r = 0; r < rows.length; r++) {
        for (var k = 0; k < rows[r].length; k++) {
            var ch = rows[r][k]
            if (/\d/.test(ch)) for (var n = 0; n < +ch; n++) b.push("")
            else b.push(ch)
        }
    }
    var ep = parts[3] && parts[3] !== "-" ? sqIndex(parts[3]) : -1
    return { b: b, w: parts[1] === "w", c: parts[2] === "-" ? "" : (parts[2] || ""), ep: ep }
}

// A puzzle row from Data.PUZZLES as an object.
function unpack(row) {
    return { fen: row[0], moves: row[1].split(" "), rating: Number(row[2]), themes: row[3] ? row[3].split(" ") : [] }
}

// Play one UCI move. Returns the new state, or null when the move is not legal.
// A promotion letter other than queen is applied after Chess.js has made the (queen) move.
function applyUci(Ch, st, u) {
    var p = parseUci(u)
    var ms = Ch.legal(st, false).filter(function (m) { return m.f === p.f && m.t === p.t })
    if (!ms.length) return null
    var n = Ch.make(st, ms[0])
    if (ms[0].promo && p.promo && p.promo !== "q") n.b[p.t] = st.w ? p.promo.toUpperCase() : p.promo
    return n
}

// Position at the start of the puzzle: the FEN with the opponent's first move played.
function startState(Ch, pz) { return applyUci(Ch, parseFen(pz.fen), pz.moves[0]) }

// Does the player's move u (UCI) fit the puzzle at index `step` of pz.moves? `after` is the position after it.
// At the last move of the solution any checkmate counts, as on Lichess.
function isExpected(Ch, pz, step, u, after) {
    if (u === pz.moves[step]) return true
    return step === pz.moves.length - 1 && !!after && Ch.status(after) === "mate"
}

// Play the rest of the solution from `step` (used by the Solution button). Returns { st, last }.
function playRest(Ch, pz, step, st) {
    var last = null
    for (var i = step; i < pz.moves.length; i++) {
        var n = applyUci(Ch, st, pz.moves[i])
        if (!n) break
        st = n; last = parseUci(pz.moves[i])
    }
    return { st: st, last: last }
}

// Simple Elo for the player's puzzle rating. Returns the new rating (never below 400).
function newRating(rating, puzzleRating, win) {
    var e = 1 / (1 + Math.pow(10, (puzzleRating - rating) / 400))
    return Math.max(400, Math.round(rating + K * ((win ? 1 : 0) - e)))
}

// Stable hash of a string (the daily puzzle is the same for everyone on the same day).
function hashKey(s) {
    var h = 7
    for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) % 1000003
    return h
}

// Index of today's puzzle. `key` is the local date, e.g. "2026-12-08". Only puzzles rated 1000-1900.
function dailyIndex(P, key) {
    var c = []
    for (var i = 0; i < P.length; i++) if (Number(P[i][2]) >= 1000 && Number(P[i][2]) <= 1900) c.push(i)
    return c.length ? c[hashKey(key) % c.length] : 0
}

function unseen(P, seen, pred) {
    var out = []
    for (var i = 0; i < P.length; i++) if (seen.indexOf(i) < 0 && pred(P[i])) out.push(i)
    return out
}
function pickFrom(list, rnd) { return list.length ? list[Math.floor(rnd() * list.length)] : -1 }

// Random puzzle near the player's rating (within 150 points), not seen recently. -1 if there are none left.
function pickRated(P, rating, seen, rnd) {
    var band = unseen(P, seen, function (r) { return Math.abs(Number(r[2]) - rating) <= 150 })
    if (!band.length) band = unseen(P, seen, function () { return true })
    return pickFrom(band, rnd)
}

// Random puzzle with a theme, near the player's rating if possible (within 300 points).
function pickTheme(P, key, rating, seen, rnd) {
    var band = unseen(P, seen, function (r) { return hasTheme(r, key) && Math.abs(Number(r[2]) - rating) <= 300 })
    if (!band.length) band = unseen(P, seen, function (r) { return hasTheme(r, key) })
    return pickFrom(band, rnd)
}

// Themes with at least `min` puzzles, for the picker: [{ key, label, count }].
function themeList(P, min) {
    var counts = {}
    for (var i = 0; i < P.length; i++) {
        var ts = P[i][3] ? P[i][3].split(" ") : []
        for (var k = 0; k < ts.length; k++) counts[ts[k]] = (counts[ts[k]] || 0) + 1
    }
    var out = []
    for (var j = 0; j < THEME_ORDER.length; j++) {
        var key = THEME_ORDER[j]
        if ((counts[key] || 0) >= min) out.push({ key: key, label: LABEL[key], count: counts[key] })
    }
    return out
}

// Remember a puzzle index in the list of recently seen puzzles (at most 300 kept).
function remember(seen, idx) {
    var s = seen.filter(function (x) { return x !== idx })
    s.push(idx)
    return s.length > 300 ? s.slice(s.length - 300) : s
}

if (typeof module !== "undefined") module.exports = {
    sq: sq, sqIndex: sqIndex, parseUci: parseUci, uciOf: uciOf, themeLabel: themeLabel, hasTheme: hasTheme,
    parseFen: parseFen, unpack: unpack, applyUci: applyUci, startState: startState, isExpected: isExpected,
    playRest: playRest, newRating: newRating, hashKey: hashKey, dailyIndex: dailyIndex, pickRated: pickRated,
    pickTheme: pickTheme, themeList: themeList, remember: remember, START_RATING: START_RATING
}

.pragma library
// Word chain helpers: index of the word list, validation of a player word, and the tablet's reply.

// Index of 3 to 8 letter lowercase words: set (membership), by (first letter -> words), count (first letter -> number of words).
function build(text) {
    var set = {}, by = {}, count = {}
    var lines = (text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var w = lines[i].trim()
        if (w.length < 3 || w.length > 8 || !/^[a-z]+$/.test(w) || set[w]) continue
        set[w] = true
        var f = w[0]
        if (!by[f]) { by[f] = []; count[f] = 0 }
        by[f].push(w); count[f]++
    }
    return { set: set, by: by, count: count }
}

// "" if w may be played now, otherwise a short reason. `required` is "" for the opening word.
function check(idx, w, required, used) {
    if (w.length < 3) return "Words need at least 3 letters"   // t: "Words need at least 3 letters"
    if (!/^[a-z]+$/.test(w)) return "Letters only, please"   // t: "Letters only, please"
    if (required && w[0] !== required) return "Must start with " + required.toUpperCase()   // t: "Must start with %1"
    if (used[w]) return w.toUpperCase() + " is already played"   // t: "%1 is already played"
    if (!idx.set[w]) return w.toUpperCase() + " is not in the word list"   // t: "%1 is not in the word list"
    return ""
}

// The tablet's reply starting with `letter`. Easy: random. Hard: prefers words whose last letter
// starts the fewest words, so the player runs out sooner. Returns null when it has no word.
function reply(idx, letter, used, level, rnd) {
    var list = (idx.by[letter] || []).filter(function(w) { return !used[w] })
    if (!list.length) return null
    if (level === "hard") {
        var best = Infinity, pool = []
        for (var i = 0; i < list.length; i++) {
            var c = idx.count[list[i][list[i].length - 1]] || 0
            if (c < best) { best = c; pool = [list[i]] } else if (c === best) pool.push(list[i])
        }
        list = pool
    }
    return list[Math.floor(rnd() * list.length)]
}

// Hint: a playable word. Prefers everyday words (the optional `common` array) of 4 to 6 letters whose last letter
// starts the fewest words, so the tablet runs out sooner (alphabetical among equals). Returns null when no word fits.
function suggest(idx, required, used, common) {
    var pool = []
    if (required) pool = idx.by[required] || []
    else for (var f in idx.by) pool = pool.concat(idx.by[f])
    var free = pool.filter(function(w) { return !used[w] })
    if (common) {
        var cs = {}
        common.forEach(function(w) { cs[w] = 1 })
        var cf = free.filter(function(w) { return cs[w] })
        if (cf.length) free = cf
    }
    var mid = free.filter(function(w) { return w.length >= 4 && w.length <= 6 })
    if (mid.length) free = mid
    var best = null, bestC = Infinity
    for (var i = 0; i < free.length; i++) {
        var w = free[i], c = idx.count[w[w.length - 1]] || 0
        if (c < bestC || (c === bestC && w < best)) { bestC = c; best = w }
    }
    return best
}

if (typeof module !== "undefined") module.exports = { build: build, check: check, reply: reply, suggest: suggest }

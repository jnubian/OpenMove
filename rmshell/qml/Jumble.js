.pragma library
// Jumble helpers: a bank of everyday words and random scrambles that never equal the original.
var BANK = ["apple", "bridge", "planet", "garden", "window", "castle", "pencil", "orange", "rabbit", "winter",
"summer", "forest", "mirror", "violin", "banana", "coffee", "dinner", "feather", "guitar", "hammer",
"jacket", "kitten", "lemon", "magnet", "pillow", "rocket", "saddle", "tennis", "umbrella", "valley",
"wizard", "yellow", "anchor", "basket", "candle", "dragon", "engine", "friend", "glacier", "island",
"jungle", "kettle", "ladder", "market", "needle", "orchid", "parrot", "quiet", "rainbow", "sailor",
"tiger", "unicorn", "velvet", "whistle", "biscuit", "pepper", "puzzle", "silver", "thunder", "bottle",
"camera", "desert", "falcon", "goblet", "honey", "insect", "jigsaw", "koala", "lantern", "meadow",
"noodle", "opera", "pirate", "quartz", "reptile", "shadow", "toffee", "vision", "walnut", "cactus",
"dolphin", "harvest", "journal", "kitchen", "library", "monkey", "pocket", "rhythm", "sandal", "teapot",
"cottage", "blanket", "chimney", "diamond", "emerald", "fishing", "giraffe", "hockey", "iceberg", "jewel",
"lobster", "mustard", "nectar", "octopus", "penguin", "rooster", "squirrel", "trumpet", "vanilla", "weather",
"cabbage", "morning", "evening", "bicycle", "compass", "dentist", "hamster", "lizard", "medal", "shovel"]

// Random permutation of the letters of w that is not w itself (w must have at least two distinct letters).
function scramble(w, rnd) {
    var a = w.split("")
    for (var tries = 0; tries < 200; tries++) {
        for (var i = a.length - 1; i > 0; i--) {
            var j = Math.floor(rnd() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t
        }
        if (a.join("") !== w) return a
    }
    return a
}

// n distinct random words from the bank.
function pick(n, rnd) {
    var pool = BANK.slice(), out = []
    while (out.length < n && pool.length) {
        var k = Math.floor(rnd() * pool.length)
        out.push(pool[k]); pool.splice(k, 1)
    }
    return out
}

// Hint: the next correct letter. scr = scrambled letters, picked = indices of scr tapped so far.
// Returns {wrong: false, tile, slot, letter} (tap this tile into this slot) or, when the letters
// picked so far already differ from the word, {wrong: true, slot} (the first wrong slot).
function hint(word, scr, picked) {
    for (var k = 0; k < picked.length; k++) if (scr[picked[k]] !== word[k]) return { wrong: true, slot: k }
    var slot = picked.length
    if (slot >= word.length) return null
    for (var i = 0; i < scr.length; i++) if (picked.indexOf(i) < 0 && scr[i] === word[slot]) return { wrong: false, tile: i, slot: slot, letter: word[slot] }
    return null
}

if (typeof module !== "undefined") module.exports = { BANK: BANK, scramble: scramble, hint: hint }

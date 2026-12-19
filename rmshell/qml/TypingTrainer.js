.pragma library
// Typing trainer helpers: practice passages, speed and accuracy maths, and target markup.
// Passages use only letters, spaces, commas and periods so every key is on the on-screen keyboard.
var PASSAGES = [
"The morning light crept over the hills and touched the quiet village. Smoke rose from a few chimneys, and somewhere a dog barked twice, then stopped.",
"Good habits are built one small choice at a time. Practice a little every day, keep notes on what went well, and be patient with the slow weeks.",
"A river never hurries, yet it always reaches the sea. Water finds the lowest path, cuts through stone, and carries leaves and sand along the way.",
"Please remember to bring the blue folder, the spare charger, and a bottle of water. The meeting starts at nine, so plan to arrive a few minutes early.",
"Libraries hold more than books. They offer quiet rooms, free computers, maps of old towns, and librarians who love helping people find exactly what they need.",
"When the storm passed, the garden looked washed and bright. Puddles reflected the sky, snails crossed the path, and the air smelled of wet earth.",
"Every craft has its own patience. A potter waits for clay to dry, a carpenter measures twice before cutting, and a writer rewrites a sentence until it sings.",
"The train left the station just as the rain began. Inside, passengers opened newspapers, shared sandwiches, and watched the fields slide past the window.",
"Cooking is simple once you know a few basics. Heat the pan, add a little oil, season with salt early, and taste as you go until the flavour feels right.",
"Stars are older than the planets that circle them. On a clear night, far from city lights, the sky shows thousands of them, each one a distant sun.",
"Walking slowly through the market, she noticed bowls of red peppers, baskets of plums, and a man selling honey from small glass jars with handwritten labels.",
"A good story begins with a question. Who wants something, what stands in the way, and why does it matter. Answer those, and the reader will keep turning pages."
]

// Words-mode target: n random words from a newline separated list, 3 to 8 letters, joined by spaces.
var listsCache = null
// The word list parsed once and shared: dict (lookup), arr (words of 3+ letters), pool (3-8 lowercase letters).
function wordLists(text) {
    if (listsCache) return listsCache
    var dict = {}, arr = [], pool = []
    var lines = (text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var w = lines[i]
        if (!w) continue
        dict[w] = 1
        if (w.length >= 3) arr.push(w)
        w = w.trim()
        if (w.length >= 3 && w.length <= 8 && /^[a-z]+$/.test(w)) pool.push(w)
    }
    if (arr.length) listsCache = { dict: dict, arr: arr, pool: pool }
    return { dict: dict, arr: arr, pool: pool }
}

function wordTarget(pool, n, rnd) {
    if (!pool || !pool.length) return ""
    var out = []
    for (var k = 0; k < n; k++) out.push(pool[Math.floor(rnd() * pool.length)])
    return out.join(" ")
}

// Gross words per minute: five characters count as one word.
function wpm(chars, ms) {
    if (ms <= 0) return 0
    return Math.round((chars / 5) / (ms / 60000))
}

// Percentage of keystrokes that were correct at the moment they were typed.
function accuracy(keys, errs) {
    if (keys <= 0) return 100
    return Math.max(0, Math.round((keys - errs) * 100 / keys))
}

// Rich text for the target: typed-correct in black, typed-wrong in red, cursor underlined, rest grey.
function markup(target, typed) {
    var out = ""
    for (var i = 0; i < target.length; i++) {
        var c = target[i] === " " ? "&nbsp;\u200b" : target[i]   // nbsp keeps the space visible, the zero-width space lets lines wrap
        if (i < typed.length) {
            var ok = typed[i].toLowerCase() === target[i].toLowerCase()
            out += ok ? c : "<font color=\"#d4141c\"><u>" + c + "</u></font>"
        } else if (i === typed.length) {
            out += "<font color=\"#1f5fbf\"><u><b>" + c + "</b></u></font>"
        } else {
            out += "<font color=\"#888\">" + c + "</font>"
        }
    }
    return out
}

// Number of wrong characters among the first typed.length positions.
function wrongCount(target, typed) {
    var n = 0
    for (var i = 0; i < typed.length && i < target.length; i++) if (typed[i].toLowerCase() !== target[i].toLowerCase()) n++
    return n
}

.pragma library
// Cryptogram helpers: public-domain quote bank, random substitution ciphers and checking.
var L = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

var QUOTES = [
["Well done is better than well said.", "Benjamin Franklin"],
["Early to bed and early to rise makes a man healthy, wealthy, and wise.", "Benjamin Franklin"],
["Time is money.", "Benjamin Franklin"],
["A penny saved is a penny earned.", "Benjamin Franklin"],
["In this world nothing can be said to be certain, except death and taxes.", "Benjamin Franklin"],
["Three may keep a secret, if two of them are dead.", "Benjamin Franklin"],
["There are no gains without pains.", "Benjamin Franklin"],
["Fish and visitors smell in three days.", "Benjamin Franklin"],
["To be, or not to be, that is the question.", "William Shakespeare"],
["All the world's a stage, and all the men and women merely players.", "William Shakespeare"],
["All that glitters is not gold.", "William Shakespeare"],
["Brevity is the soul of wit.", "William Shakespeare"],
["The course of true love never did run smooth.", "William Shakespeare"],
["This above all: to thine own self be true.", "William Shakespeare"],
["Neither a borrower nor a lender be.", "William Shakespeare"],
["The better part of valour is discretion.", "William Shakespeare"],
["Uneasy lies the head that wears a crown.", "William Shakespeare"],
["Parting is such sweet sorrow.", "William Shakespeare"],
["What's in a name? That which we call a rose by any other name would smell as sweet.", "William Shakespeare"],
["Cowards die many times before their deaths; the valiant never taste of death but once.", "William Shakespeare"],
["The fault, dear Brutus, is not in our stars, but in ourselves.", "William Shakespeare"],
["We are such stuff as dreams are made on, and our little life is rounded with a sleep.", "William Shakespeare"],
["There is nothing either good or bad, but thinking makes it so.", "William Shakespeare"],
["Lord, what fools these mortals be!", "William Shakespeare"],
["Something is rotten in the state of Denmark.", "William Shakespeare"],
["Be not afraid of greatness: some are born great, some achieve greatness, and some have greatness thrust upon them.", "William Shakespeare"],
["Our doubts are traitors, and make us lose the good we oft might win, by fearing to attempt.", "William Shakespeare"],
["Hell is empty and all the devils are here.", "William Shakespeare"],
["There is a tide in the affairs of men which taken at the flood leads on to fortune.", "William Shakespeare"],
["Cry havoc, and let slip the dogs of war.", "William Shakespeare"],
["Friends, Romans, countrymen, lend me your ears.", "William Shakespeare"],
["Love all, trust a few, do wrong to none.", "William Shakespeare"],
["Silence is the sleep that nourishes wisdom.", "Francis Bacon"],
["Knowledge is power.", "Francis Bacon"],
["Money is a good servant but a bad master.", "Francis Bacon"],
["It is a truth universally acknowledged, that a single man in possession of a good fortune, must be in want of a wife.", "Jane Austen"],
["It was the best of times, it was the worst of times.", "Charles Dickens"],
["Please, sir, I want some more.", "Charles Dickens"],
["Call me Ishmael.", "Herman Melville"],
["Happy families are all alike; every unhappy family is unhappy in its own way.", "Leo Tolstoy"],
["Four score and seven years ago our fathers brought forth on this continent a new nation.", "Abraham Lincoln"],
["With malice toward none, with charity for all.", "Abraham Lincoln"],
["Government of the people, by the people, for the people.", "Abraham Lincoln"],
["Give me liberty, or give me death!", "Patrick Henry"],
["These are the times that try men's souls.", "Thomas Paine"],
["We hold these truths to be self-evident, that all men are created equal.", "Thomas Jefferson"],
["And ye shall know the truth, and the truth shall make you free.", "John 8:32, King James Bible"],
["Ask, and it shall be given you; seek, and ye shall find; knock, and it shall be opened unto you.", "Matthew 7:7, King James Bible"],
["Pride goeth before destruction, and an haughty spirit before a fall.", "Proverbs 16:18, King James Bible"],
["A soft answer turneth away wrath.", "Proverbs 15:1, King James Bible"],
["Hope deferred maketh the heart sick.", "Proverbs 13:12, King James Bible"],
["Blessed are the peacemakers, for they shall be called the children of God.", "Matthew 5:9, King James Bible"],
["Man shall not live by bread alone.", "Matthew 4:4, King James Bible"],
["Let him that is without sin among you cast the first stone.", "John 8:7, King James Bible"],
["Charity suffereth long, and is kind.", "1 Corinthians 13:4, King James Bible"],
["Of making many books there is no end.", "Ecclesiastes 12:12, King James Bible"],
["Vanity of vanities, saith the Preacher; all is vanity.", "Ecclesiastes 1:2, King James Bible"],
["In the beginning was the Word.", "John 1:1, King James Bible"],
["Judge not, that ye be not judged.", "Matthew 7:1, King James Bible"],
["Ye are the light of the world.", "Matthew 5:14, King James Bible"],
["Consider the lilies of the field, how they grow.", "Matthew 6:28, King James Bible"],
["Let there be light: and there was light.", "Genesis 1:3, King James Bible"],
["Hope is the thing with feathers that perches in the soul.", "Emily Dickinson"],
["I'm nobody! Who are you?", "Emily Dickinson"],
["Because I could not stop for Death, he kindly stopped for me.", "Emily Dickinson"],
["Tyger Tyger, burning bright, in the forests of the night.", "William Blake"],
["The child is father of the man.", "William Wordsworth"],
["A thing of beauty is a joy for ever.", "John Keats"],
["Beauty is truth, truth beauty.", "John Keats"],
["Look on my works, ye Mighty, and despair!", "Percy Bysshe Shelley"],
["Quoth the Raven, Nevermore.", "Edgar Allan Poe"],
["They also serve who only stand and wait.", "John Milton"],
["Better to reign in Hell, than serve in Heav'n.", "John Milton"],
["Stone walls do not a prison make, nor iron bars a cage.", "Richard Lovelace"],
["I could not love thee, Dear, so much, Loved I not Honour more.", "Richard Lovelace"],
["Who in the world am I? Ah, that's the great puzzle!", "Lewis Carroll"],
["Curiouser and curiouser!", "Lewis Carroll"],
["We're all mad here.", "Lewis Carroll"],
["I went to the woods because I wished to live deliberately.", "Henry David Thoreau"],
["Most men lead lives of quiet desperation.", "Henry David Thoreau"],
["Simplify, simplify.", "Henry David Thoreau"],
["Nothing great was ever achieved without enthusiasm.", "Ralph Waldo Emerson"],
["Those who cannot remember the past are condemned to repeat it.", "George Santayana"],
["He who has a why to live can bear almost any how.", "Friedrich Nietzsche"],
["The unexamined life is not worth living.", "Plato"],
["I think, therefore I am.", "Rene Descartes"],
["Life is short, and art is long.", "Hippocrates"],
["Give me a lever long enough and a fulcrum on which to place it, and I shall move the world.", "Archimedes"],
["The journey of a thousand miles begins with one step.", "Lao Tzu"],
["All warfare is based on deception.", "Sun Tzu"],
["The pen is mightier than the sword.", "Edward Bulwer-Lytton"],
["O what a tangled web we weave, when first we practise to deceive!", "Walter Scott"],
["Nature does nothing in vain.", "Aristotle"],
["Well begun is half done.", "Aristotle"],
["Fortune favours the bold.", "Virgil"],
["Veni, vidi, vici.", "Julius Caesar"],
["Know thyself.", "Delphic maxim"],
["Honesty is the best policy.", "Proverb"],
["Necessity is the mother of invention.", "Proverb"],
["Haste makes waste.", "Proverb"],
["Actions speak louder than words.", "Proverb"],
["Where there is a will, there is a way.", "Proverb"],
["Speech is silver, silence is golden.", "Proverb"],
["The early bird catches the worm.", "Proverb"],
["A little knowledge is a dangerous thing.", "Alexander Pope"],
["To err is human, to forgive divine.", "Alexander Pope"],
["Hope springs eternal in the human breast.", "Alexander Pope"],
["The proper study of mankind is man.", "Alexander Pope"],
["Where ignorance is bliss, 'tis folly to be wise.", "Thomas Gray"]
]

// Random permutation of the 26 letters with no letter mapped to itself.
// key[p] = cipher letter for plain letter index p.
function randomKey(rnd) {
    var a = []
    for (;;) {
        a = []
        for (var i = 0; i < 26; i++) a.push(i)
        for (var j = 25; j > 0; j--) { var k = Math.floor(rnd() * (j + 1)); var t = a[j]; a[j] = a[k]; a[k] = t }
        var ok = true
        for (var m = 0; m < 26; m++) if (a[m] === m) { ok = false; break }
        if (ok) break
    }
    var s = ""
    for (var n = 0; n < 26; n++) s += L[a[n]]
    return s
}

// Build the cipher text for quote index qi with the given key.
function encrypt(text, key) {
    var out = ""
    text = text.toUpperCase()
    for (var i = 0; i < text.length; i++) {
        var c = text[i], p = L.indexOf(c)
        out += p >= 0 ? key[p] : c
    }
    return out
}

// inv[cipher letter index] = plain letter (a letter of L), or "" if unused.
function inverse(key) {
    var inv = []
    for (var i = 0; i < 26; i++) inv.push("")
    for (var p = 0; p < 26; p++) inv[L.indexOf(key[p])] = L[p]
    return inv
}

// Cipher letters present in the cipher text, as an array of cipher indices.
function usedCipher(enc) {
    var seen = [], out = []
    for (var i = 0; i < enc.length; i++) {
        var q = L.indexOf(enc[i])
        if (q >= 0 && seen.indexOf(q) < 0) { seen.push(q); out.push(q) }
    }
    return out
}

// Pick a quote index not in `seen` (an array). Returns -1 when all are seen.
function pickIndex(seen, rnd) {
    var free = []
    for (var i = 0; i < QUOTES.length; i++) if (seen.indexOf(i) < 0 && QUOTES[i][0].length <= 112) free.push(i)   // the very longest quotes would not fit above the keys
    if (!free.length) return -1
    return free[Math.floor(rnd() * free.length)]
}

// Tokenise the cipher text into words of cells: {ch, ci} where ci is the cipher index or -1.
function layout(enc) {
    var words = [], cur = []
    for (var i = 0; i < enc.length; i++) {
        var c = enc[i]
        if (c === " ") { if (cur.length) words.push(cur); cur = []; continue }
        var q = L.indexOf(c)
        cur.push({ ch: c, ci: q })
    }
    if (cur.length) words.push(cur)
    return words
}

// Number of cipher letters decoded correctly and the total.
function score(enc, key, guess) {
    var inv = inverse(key), used = usedCipher(enc), ok = 0
    for (var i = 0; i < used.length; i++) if (guess[used[i]] === inv[used[i]]) ok++
    return { ok: ok, total: used.length }
}

// Hint: the most frequent cipher letter (index) that is not solved yet, or -1. inv = inverse(key).
function hintLetter(enc, inv, guess) {
    var cnt = {}, best = -1
    for (var i = 0; i < enc.length; i++) { var q = L.indexOf(enc[i]); if (q >= 0) cnt[q] = (cnt[q] || 0) + 1 }
    for (var k = 0; k < 26; k++) if (cnt[k] && guess[k] !== inv[k] && (best < 0 || cnt[k] > cnt[best])) best = k
    return best
}

if (typeof module !== "undefined") module.exports = { L: L, QUOTES: QUOTES, randomKey: randomKey, encrypt: encrypt, inverse: inverse, usedCipher: usedCipher, score: score, hintLetter: hintLetter }

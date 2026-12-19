.pragma library
// Five Letters helpers: curated common answers, scoring, daily pick.
var answers = ("about above abuse actor acute admit adopt adult after again agent agree ahead alarm album alert alike alive allow alone along alter among anger angle angry apart apple apply arena argue arise armor aside asset audio avoid awake award aware badly baker basic basis beach began begin being below bench berry birth black blade blame blank blast blaze bless blind block blood bloom board boast bonus boost booth bound brain brand brave bread break breed brick bride brief bring broad broke brown brush build built bunch burst buyer cabin cable candy carry catch cause chain chair chalk charm chart chase cheap check cheek cheer chess chest chief child chill choir chose civil claim class clean clear clerk click cliff climb clock close cloth cloud coach coast color couch could count court cover crack craft crane crash crazy cream crime crisp cross crowd crown crush curve cycle daily dance dealt death debut delay depth dirty doubt dozen draft drain drama drank drawn dream dress dried drift drill drink drive drove dying eager eagle early earth eight elbow elder elect empty enemy enjoy enter entry equal error essay event every exact exist extra faint fairy faith false fancy fault feast fence fever fiber field fifth fifty fight final first flame flash fleet flesh float flock flood floor flour fluid flute focus force forge forth forty forum found frame frank fraud fresh front frost fruit fully funny giant given glass globe glory glove grace grade grain grand grant grape grass grave great green greet grief grill grind gross group grown guard guess guest guide habit happy harsh heart heavy hello hence honey honor horse hotel house human humor hurry ideal image imply index inner input irony issue ivory jelly jewel joint judge juice knife knock known label labor large laser later laugh layer learn lease least leave legal lemon level light limit linen liver local logic loose lover lower loyal lucky lunar lunch magic major maple march match maybe mayor meant medal media melon mercy merge merit metal meter might minor minus mixed model money month moral motor mount mouse mouth movie music naive nerve never newly night noble noise north novel nurse ocean offer often olive onion opera orbit order other ought outer owner paint panel panic paper party pasta patch pause peace pearl phase phone photo piano piece pilot pitch pizza place plain plane plant plate plaza point polar porch pound power press price pride prime print prior prize proof proud prove pulse punch pupil queen quick quiet quite quote radio raise rally ranch range rapid ratio reach react ready realm rebel refer relax reply rider ridge rifle right rigid risky rival river roast robot rocky roman rough round route royal rural sadly salad sauce scale scare scene scope score scout sense serve seven shade shake shall shape share sharp sheep sheet shelf shell shift shine shirt shock shoot shore short shout sight silly since sixth skill skirt sleep slice slide slope small smart smell smile smoke snake solid solve sorry sound south space spare speak speed spell spend spice spike spine split spoke spoon sport spray squad stack staff stage stair stake stamp stand stare start state steal steam steel steep steer stick stiff still stock stone stood store storm story stove strip stuck study stuff style sugar suite sunny super sweep sweet swept swift swing sword table taste teach tenth thank theme there thick thing think third those three threw throw thumb tiger tight timer tired title toast today token tooth topic torch total touch tough tower trace track trade trail train trait treat trend trial tribe trick tried troop truck truly trunk trust truth twice twist ultra uncle under union unite unity until upper upset urban usage usual valid value vapor vault venue verse video vigor villa vinyl viola virus visit vital vivid vocal voice voter wagon waste watch water weary weave weigh weird whale wheat wheel where which while white whole whose widen widow width witch woman world worry worse worst worth would wound wrist write wrong yacht young youth zebra").split(" ")

// feedback per letter: 2 = right place, 1 = elsewhere in word, 0 = absent
function score(guess, answer) {
    var r = [0, 0, 0, 0, 0], left = {}, i
    for (i = 0; i < 5; i++) {
        if (guess[i] === answer[i]) r[i] = 2
        else left[answer[i]] = (left[answer[i]] || 0) + 1
    }
    for (i = 0; i < 5; i++) {
        if (r[i] === 0 && left[guess[i]] > 0) { r[i] = 1; left[guess[i]]-- }
    }
    return r
}
function dayNumber(d) { return Math.floor((Date.UTC(d.getFullYear(), d.getMonth(), d.getDate())) / 86400000) }
function dateKey(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2) }
function dailyWord(d) {
    var n = dayNumber(d)
    return answers[(n * 7919 + 13) % answers.length]
}
// keyboard letter states from guesses: best state per letter
function letterStates(guesses, answer) {
    var s = {}
    guesses.forEach(function(g) {
        var r = score(g, answer)
        for (var i = 0; i < 5; i++) s[g[i]] = Math.max(s[g[i]] === undefined ? -1 : s[g[i]], r[i])
    })
    return s
}

// Hint: a good next guess from the common word list that fits every clue so far.
// Returns {word, left} (left = how many words still fit) or null.
function hint(guesses, answer, list) {
    if (!guesses.length) return { word: list.indexOf("crane") >= 0 ? "crane" : list[0], left: list.length }
    var fb = guesses.map(function(g) { return score(g, answer).join("") })
    var cands = list.filter(function(w) {
        for (var i = 0; i < guesses.length; i++) if (score(guesses[i], w).join("") !== fb[i]) return false
        return true
    })
    if (!cands.length) return null
    if (cands.length <= 2) return { word: cands[0], left: cands.length }
    var gs = cands.length > 40 ? cands.filter(function(_, i) { return i % Math.ceil(cands.length / 40) === 0 }) : cands
    var ts = cands.length > 300 ? cands.filter(function(_, i) { return i % Math.ceil(cands.length / 300) === 0 }) : cands
    var best = null, bestN = -1
    gs.forEach(function(g) {
        var seen = {}, n = 0
        ts.forEach(function(t) { var k = score(g, t).join(""); if (!seen[k]) { seen[k] = 1; n++ } })
        if (n > bestN) { bestN = n; best = g }
    })
    return { word: best, left: cands.length }
}

if (typeof module !== "undefined") module.exports = { answers: answers, score: score, hint: hint }

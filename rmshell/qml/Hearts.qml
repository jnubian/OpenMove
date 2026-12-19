import QtQuick
import "Cards.js" as C
import "HintsCards.js" as HC
Item {
    id: hz
    readonly property var names: ["You", "Ada", "Bram", "Cees"]   // t: "You"
    property var hands: [[], [], [], []]
    property var trick: []                    // [{p, c}]
    property int leader: 0
    property int turn: 0
    property bool broken: false
    property var taken: [0, 0, 0, 0]          // points this hand
    property var scores: [0, 0, 0, 0]
    property int handNo: 0
    property int phase: 0                     // 0 pass, 1 play, 2 hand over, 3 game over
    property var passSel: []
    property string msg: ""      // English, shown through root.t
    // t: "Pick 3 cards to pass left"  // t: "Pick 3 cards to pass across"  // t: "Pick 3 cards to pass right"  // t: "You shot the moon!"  // t: "%1 shot the moon!"
    // t: "Hand over · you took %1"  // t: "You win the game!"  // t: "%1 wins the game"
    property int tricksPlayed: 0
    readonly property var passDir: [1, 3, 2, 0]   // left, right, across, hold
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property var hintCards: []                // cards outlined by the hint button
    property string hintText: ""
    property int hints: 0                     // hints used this game
    function clearHint() { hintCards = []; hintText = ""; hintT.stop() }
    function showHint() {
        if (hintText !== "") { hintT.restart(); return }
        var r
        if (phase === 0) { r = HC.heartsPass(hands[0], ["", "left", "across", "right"][passDir[handNo % 4]]); hintCards = r.cards; hintText = r.reason }
        else if (phase === 1 && turn === 0) { r = HC.heartsPlay(hands[0], legal(0), trick, { tricksPlayed: tricksPlayed }); hintCards = [r.card]; hintText = r.reason }
        else { hintCards = []; hintText = phase === 1 ? "No hint: wait for your turn." : "No hint: the hand is over." ; hintT.restart(); return }
        hints++; hintT.restart()
    }
    // hintText is English, shown through root.t. HintsCards.js heartsPass / heartsPlay:
    // t: "No hint: wait for your turn."  // t: "No hint: the hand is over."
    // t: "Pass %1 left: %2."  // t: "Pass %1 across: %2."  // t: "Pass %1 right: %2."  // t: "the Q♠ costs 13 points"  // t: "you would have to play them when the Q♠ is led"
    // t: "high hearts win tricks that are full of points"  // t: "high cards in short suits are easy to get stuck with"
    // t: "The %1 leads the first trick."  // t: "The %1 is your only legal card."  // t: "Lead the %1: a low card from a safe suit is unlikely to win a trick full of points."
    // t: "You play last and the trick has no points, so winning is safe: spend your highest card, the %1."
    // t: "The %1 stays under the %2, so someone else takes the trick."  // t: "The %1 stays under the %2, so someone else takes the trick and its %3 point."
    // t: "The %1 stays under the %2, so someone else takes the trick and its %3 points."
    // t: "Every card you can follow with beats the %1, so play the lowest, the %2."  // t: "Every card you can follow with beats the %1, so play the lowest, the %2. You must take the %3 point in this trick."
    // t: "Every card you can follow with beats the %1, so play the lowest, the %2. You must take the %3 points in this trick."
    // t: "You can't follow suit: dump the Q♠ on someone else, it costs 13 points."  // t: "You can't follow suit: dump your highest heart, the %1, each heart is a point for whoever wins this trick."
    // t: "You can't follow suit: dump your highest card, the %1, while it is safe to."
    Timer { id: hintT; interval: 8000; onTriggered: hz.clearHint() }
    Timer { interval: 500; running: root.page.indexOf("#hint") > 0; onTriggered: hz.showHint() }
    function v(c) { return c.r === 1 ? 14 : c.r }
    function pts(c) { return c.s === 1 ? 1 : (c.s === 0 && c.r === 12 ? 13 : 0) }
    function sortHand(h) { return h.slice().sort(function(a, b) { var so = [3, 2, 0, 1]; return so[a.s] - so[b.s] || v(a) - v(b) }) }   // ♣ ♦ ♠ ♥
    function deal() {
        var d = C.deck(1), h = [[], [], [], []]
        for (var i = 0; i < 52; i++) h[i % 4].push(d[i])
        clearHint(); hands = h.map(sortHand); trick = []; broken = false; taken = [0, 0, 0, 0]; tricksPlayed = 0; passSel = []
        phase = passDir[handNo % 4] === 0 ? 1 : 0
        msg = phase === 0 ? "Pick 3 cards to pass " + ["", "left", "across", "right"][passDir[handNo % 4]] : ""
        if (phase === 1) startPlay()
    }
    function botPass(h) { return h.slice().sort(function(a, b) { return (pts(b) * 3 + v(b)) - (pts(a) * 3 + v(a)) }).slice(0, 3) }
    function doPass() {
        var dir = passDir[handNo % 4], give = [], h = hands.map(function(x) { return x.slice() })
        for (var p = 0; p < 4; p++) give.push(p === 0 ? passSel.map(function(i) { return hands[0][i] }) : botPass(hands[p]))
        for (p = 0; p < 4; p++) h[p] = h[p].filter(function(c) { return give[p].indexOf(c) < 0 })
        for (p = 0; p < 4; p++) h[(p + dir) % 4] = h[(p + dir) % 4].concat(give[p])
        clearHint(); hands = h.map(sortHand); passSel = []; phase = 1; startPlay()
    }
    function startPlay() {
        for (var p = 0; p < 4; p++) if (hands[p].some(function(c) { return c.s === 3 && c.r === 2 })) { leader = p; turn = p }
        msg = ""; if (turn !== 0) bot.restart()
    }
    function legal(p) {
        var h = hands[p]
        if (!trick.length) {
            if (tricksPlayed === 0) return h.filter(function(c) { return c.s === 3 && c.r === 2 })
            var nonH = h.filter(function(c) { return c.s !== 1 })
            return broken || !nonH.length ? h : nonH
        }
        var suit = trick[0].c.s, follow = h.filter(function(c) { return c.s === suit })
        if (follow.length) return follow
        if (tricksPlayed === 0) { var safe = h.filter(function(c) { return !pts(c) }); if (safe.length) return safe }
        return h
    }
    function play(p, c) {
        if (p === 0) clearHint()
        var h = hands.map(function(x) { return x.slice() }); h[p] = h[p].filter(function(x) { return x !== c }); hands = h
        if (c.s === 1) broken = true
        trick = trick.concat([{ p: p, c: c }])
        if (trick.length === 4) { turn = -1; collect.restart() } else { turn = (p + 1) % 4; if (turn !== 0) bot.restart() }
    }
    function botMove() {
        var p = turn, opts = legal(p), pick
        if (!trick.length) pick = opts.slice().sort(function(a, b) { return (pts(a) * 20 + v(a)) - (pts(b) * 20 + v(b)) })[0]
        else {
            var suit = trick[0].c.s, win = Math.max.apply(null, trick.filter(function(t) { return t.c.s === suit }).map(function(t) { return v(t.c) }))
            if (opts[0].s === suit) {
                var under = opts.filter(function(c) { return v(c) < win })
                pick = under.length ? under[under.length - 1] : (trick.length === 3 && !trick.some(function(t) { return pts(t.c) }) ? opts[opts.length - 1] : opts[0])
            } else {
                var q = opts.filter(function(c) { return c.s === 0 && c.r === 12 })
                pick = q.length ? q[0] : opts.slice().sort(function(a, b) { return (pts(b) * 20 + v(b)) - (pts(a) * 20 + v(a)) })[0]
            }
        }
        play(p, pick)
    }
    function endTrick() {
        var suit = trick[0].c.s, best = trick[0]
        trick.forEach(function(t) { if (t.c.s === suit && v(t.c) > v(best.c)) best = t })
        var tk = taken.slice(); trick.forEach(function(t) { tk[best.p] += pts(t.c) }); taken = tk
        trick = []; tricksPlayed++; leader = best.p; turn = best.p
        if (tricksPlayed === 13) { endHand(); return }
        if (turn !== 0) bot.restart()
    }
    function endHand() {
        var tk = taken.slice(), moon = tk.indexOf(26)
        if (moon >= 0) tk = tk.map(function(x, i) { return i === moon ? 0 : 26 })
        var sc = scores.map(function(s, i) { return s + tk[i] }); scores = sc
        msg = moon >= 0 ? names[moon] + " shot the moon!" : "Hand over · you took " + tk[0]
        handNo++
        if (Math.max.apply(null, sc) >= 100) { var lo = Math.min.apply(null, sc); phase = 3; msg = (sc[0] === lo ? "You win the game!" : names[sc.indexOf(lo)] + " wins the game") } else phase = 2
    }
    Timer { id: bot; interval: 650; onTriggered: if (hz.turn > 0) hz.botMove() }
    Timer { id: collect; interval: 1300; onTriggered: hz.endTrick() }
    Component.onCompleted: deal()
    AppHeader { id: hd; title: root.t("Hearts"); note: root.t("TO 100 · LOWEST WINS") + (hz.phase === 3 && hz.hints > 0 ? " · " + (hz.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", hz.hints)) : "") }
    Row { id: board; anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 0
        Repeater { model: 4
            Column { width: 214.5
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.t(hz.names[index]).toUpperCase() + (hz.turn === index ? " ●" : ""); color: hz.turn === index ? root.accent : "#777" }
                Serif { anchors.horizontalCenter: parent.horizontalCenter; text: hz.scores[index]; font.pixelSize: root.fs(54); font.weight: Font.DemiBold }
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("+%1 · %2 CARDS", hz.taken[index], hz.hands[index].length); color: hz.taken[index] ? root.accent : "#666"; font.pixelSize: root.fs(18) } } } }
    Rectangle {
        id: felt; anchors.top: board.bottom; anchors.topMargin: 16; width: 858; height: 760; radius: 30; color: "#d3e9d8"; border.color: "#0f5c2a"; border.width: 3
        Repeater { model: hz.trick
            Card { rank: modelData.c.r; suit: modelData.c.s; s: 1.3
                   x: [429 - 78, 70, 429 - 78, 858 - 226][modelData.p]; y: [430, 250, 50, 250][modelData.p] } }
        Caps { anchors.horizontalCenter: parent.horizontalCenter; y: 380 - 100; visible: false; text: "" }
        Serif { x: 29; y: 654; width: 800; height: 102; visible: hz.hintText !== ""; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: root.t(hz.hintText); font.pixelSize: root.fs(26); color: root.accent }
        Serif { anchors.centerIn: parent; visible: hz.msg !== "" && !hz.trick.length; width: 760; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: root.t(hz.msg); font.pixelSize: root.fs(48); font.weight: Font.DemiBold }
    }
    Item {
        id: handBox; anchors.top: felt.bottom; anchors.topMargin: 20; width: 858; height: 200
        readonly property var ok: hz.phase === 1 && hz.turn === 0 ? hz.legal(0) : []
        Repeater { model: hz.hands[0]
            Card { x: index * Math.min(66, (858 - 114) / Math.max(1, hz.hands[0].length - 1)); y: hz.passSel.indexOf(index) >= 0 ? 0 : 30
                   rank: modelData.r; suit: modelData.s; s: 0.95; opacity: hz.phase === 1 && hz.turn === 0 && handBox.ok.indexOf(hz.hands[0][index]) < 0 ? 0.4 : 1
                   picked: hz.passSel.indexOf(index) >= 0
                   z: hz.hintCards.indexOf(hz.hands[0][index]) >= 0 ? 10 : 0
                   Rectangle { visible: hz.hintCards.indexOf(hz.hands[0][index]) >= 0; anchors.fill: parent; anchors.margins: -7; radius: 16; color: "transparent"; border.width: 6; border.color: "black" }
                   MouseArea { anchors.fill: parent; onClicked: {
                       hz.clearHint()
                       if (hz.phase === 0) { var s = hz.passSel.slice(), k = s.indexOf(index); if (k >= 0) s.splice(k, 1); else if (s.length < 3) s.push(index); hz.passSel = s }
                       else if (hz.phase === 1 && hz.turn === 0 && handBox.ok.indexOf(hz.hands[0][index]) >= 0) hz.play(0, hz.hands[0][index]) } } } }
    }
    Btn { anchors.bottom: parent.bottom; anchors.left: parent.left; width: 220; label: root.t("Hint"); visible: hz.hintsOn && hz.phase < 2; dim: hz.phase === 1 && hz.turn !== 0; onClicked: hz.showHint() }
    Btn { anchors.bottom: parent.bottom; anchors.right: parent.right; width: hz.hintsOn && hz.phase < 2 ? 626 : 858; filled: true; visible: hz.phase !== 1 || false
          label: hz.phase === 0 ? (hz.passSel.length === 3 ? root.t("Pass these 3") : root.t("Pick %1 more", 3 - hz.passSel.length)) : hz.phase === 2 ? root.t("Next hand") : root.t("New game")
          dim: hz.phase === 0 && hz.passSel.length !== 3
          onClicked: { if (hz.phase === 0) { if (hz.passSel.length === 3) hz.doPass() } else { if (hz.phase === 3) { hz.scores = [0, 0, 0, 0]; hz.handNo = 0; hz.hints = 0 } hz.deal() } } }
}

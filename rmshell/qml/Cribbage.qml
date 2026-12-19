import QtQuick
import "Cribbage.js" as C
Item {
    id: cr
    width: 858; height: 1600
    // you against the computer, first to 121. Phases: 0 throw to crib, 1 pegging, 2 counting, 3 game over
    property var dealt0: []                   // your six cards (before throwing)
    property var dealt1: []                   // computer's six cards
    property var keep: [[], []]              // four cards each kept for the hand
    property var crib: []                     // four thrown cards
    property var cut: null                    // starter card
    property var peg: null                    // pegging state from Cribbage.js
    property var scores: [0, 0]
    property var picks: []                    // your throw, as indexes into dealt0
    property var counts: []                   // counting steps: {owner, title, res}
    property int cp: 0                        // counting step shown
    property bool countOpen: false            // computer's cards face up
    property var compShow: []
    property int dealer: 0                    // 0 you, 1 computer
    property int handNo: 0
    property int phase: 0
    property int wins: 0
    property int losses: 0
    property string msg: ""
    readonly property var myCards: phase === 0 ? dealt0 : (phase === 1 && peg ? peg.hands[0] : keep[0])
    readonly property var legalMine: phase === 1 && peg && peg.turn === 0 ? C.legal(peg.hands[0], peg.total) : []
    readonly property int compCount: phase === 0 ? dealt1.length : (phase === 1 && peg ? peg.hands[1].length : 0)

    function same(a, b) { return a.r === b.r && a.s === b.s }
    function suitGlyph(s) { return ["♠", "♥", "♦", "♣"][s] }
    function cardName(c) { return C.name(c) + suitGlyph(c.s) }
    function cardX(i, n) { var step = Math.min(130, 738 / Math.max(1, n - 1)); return i * step + (738 - (n - 1) * step) / 2 }
    function compX(i, n) { return i * 80 + (786 - (n - 1) * 80) / 2 }
    function addLabel() {
        if (phase !== 2 || !counts.length || cp >= 3) return root.t("Next hand")
        return counts[cp].owner === 0 ? root.t("Add %1 for you", counts[cp].res.total) : root.t("Add %1 for the computer", counts[cp].res.total)
    }
    function holeX(i) { var row = Math.floor(i / 41), col = i % 41; if (row % 2 === 1) col = 40 - col; return 20 + col * 19.5 }
    function holeY(i) { return 22 + Math.floor(i / 41) * 40 }
    function save() { sys.writeData("cribbage", JSON.stringify({ scores: scores, handNo: handNo, wins: wins, losses: losses })) }

    function deal() {
        var d = C.deck()
        dealt0 = d.slice(0, 6).sort(function(a, b) { return a.s - b.s || a.r - b.r })
        dealt1 = d.slice(6, 12)
        keep = [[], []]; crib = []; cut = null; peg = null; picks = []; counts = []; cp = 0
        countOpen = false; compShow = []; phase = 0
        msg = dealer === 0 ? root.t("You deal. Pick 2 cards to throw into the crib (it counts for you).")
                           : root.t("The computer deals. Pick 2 cards to throw into the crib (it counts for the computer).")
    }
    function nextHand() { handNo++; dealer = handNo % 2 === 0 ? 1 : 0; deal(); save() }
    function newGame() { scores = [0, 0]; handNo = 0; dealer = 1; deal(); save() }   // same rule as nextHand: even hands, dealer 1
    function finish() {
        phase = 3
        if (scores[0] >= 121) { wins++; msg = root.t("You win the game! Well played.") }
        else { losses++; msg = root.t("The computer wins the game this time. Try again!") }
        save()
    }
    function togglePick(i) {
        var p = picks.slice(), k = p.indexOf(i)
        if (k >= 0) p.splice(k, 1); else if (p.length < 2) p.push(i)
        picks = p
    }
    function throwCards() {
        if (picks.length !== 2) return
        var mine = picks.map(function(i) { return dealt0[i] })
        var keep0 = dealt0.filter(function(c, i) { return picks.indexOf(i) < 0 })
        var cd = C.chooseDiscards(dealt1, dealer === 1)
        var keep1 = dealt1.filter(function(c) { return !cd.some(function(x) { return same(x, c) }) })
        var used = dealt0.concat(dealt1)
        var rest = C.deck().filter(function(c) { return !used.some(function(u) { return same(u, c) }) })
        var starter = rest[0]
        keep = [keep0, keep1]; crib = mine.concat(cd); cut = starter
        var sc = scores.slice(), heels = starter.r === 11
        if (heels) sc[dealer] += 2
        scores = sc
        var st = C.newPegging(keep, dealer)
        st.scores = sc.slice()
        peg = st; phase = 1
        msg = !heels ? root.t("Starter card: %1. Play cards one at a time, up to 31.", cardName(starter))
            : dealer === 0 ? root.t("Starter card: %1. His heels: 2 points for you. Play cards one at a time, up to 31.", cardName(starter))
            : root.t("Starter card: %1. His heels: 2 points for the computer. Play cards one at a time, up to 31.", cardName(starter))
        if (Math.max(sc[0], sc[1]) >= 121) { finish(); return }
        if (peg.turn === 1) bot.restart()
    }
    function describe(ev) {
        var t = ev.p === 0 ? (ev.pts > 0 ? root.t("You played %1 (count %2), scoring %3.", C.name(ev.card), ev.total, ev.pts) : root.t("You played %1 (count %2).", C.name(ev.card), ev.total))
                           : (ev.pts > 0 ? root.t("The computer played %1 (count %2), scoring %3.", C.name(ev.card), ev.total, ev.pts) : root.t("The computer played %1 (count %2).", C.name(ev.card), ev.total))
        if (ev.go) t += " " + (ev.p === 0 ? root.t("Go! You score 1 for the last card.") : root.t("Go! The computer scores 1 for the last card."))
        if (ev.last) t += " " + root.t("Last card: 1 point.")
        return t
    }
    function playPeg(p, c) {
        var st = C.pegPlay(peg, p, c)
        peg = st
        scores = st.scores.slice()
        msg = describe(st.event)
        if (Math.max(scores[0], scores[1]) >= 121) { finish(); return }
        if (st.turn === -1) { startCount(); return }
        if (st.turn === 1) bot.restart()
    }
    function botPeg() {
        var c = C.botPegCard(peg.hands[1], peg.series, peg.total)
        if (c) playPeg(1, c)
    }
    function startCount() {
        var nd = 1 - dealer
        counts = [
            { owner: nd, title: (nd === 0 ? "Your hand" : "The computer's hand"), res: C.scoreHand(keep[nd], cut, false) },
            { owner: dealer, title: (dealer === 0 ? "Your hand" : "The computer's hand"), res: C.scoreHand(keep[dealer], cut, false) },
            { owner: dealer, title: (dealer === 0 ? "Your crib" : "The computer's crib"), res: C.scoreHand(crib, cut, true) }
            // t: "Your hand"
            // t: "The computer's hand"
            // t: "Your crib"
            // t: "The computer's crib"
        ]
        phase = 2; cp = 0; countOpen = true; compShow = keep[1]
        msg = root.t("Count the hands. The starter is %1.", cardName(cut))
    }
    function addCount() {
        var k = counts[cp], sc = scores.slice()
        sc[k.owner] += k.res.total
        scores = sc
        cp++
        if (Math.max(sc[0], sc[1]) >= 121) { finish(); return }
        if (cp >= 3) msg = root.t("Hand over. Tap Next hand to deal again.")
    }

    Timer { id: bot; interval: 900; onTriggered: if (cr.phase === 1 && cr.peg && cr.peg.turn === 1) cr.botPeg() }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("cribbage") || "null")
            if (o) { wins = o.wins || 0; losses = o.losses || 0; if (o.scores && Math.max(o.scores[0], o.scores[1]) < 121) { handNo = o.handNo || 0; scores = o.scores.slice(0, 2) } }
        } catch (e) {}
        dealer = handNo % 2 === 0 ? 1 : 0
        deal()
    }

    AppHeader { id: hd; title: root.t("Cribbage"); note: root.t("TO 121 · YOU V COMPUTER") + (cr.wins + cr.losses > 0 ? " · " + cr.wins + "-" + cr.losses : "") }

    // computer's cards (backs while playing, faces when counting)
    Item {
        id: compRow; anchors.top: hd.bottom; anchors.topMargin: 6; width: 858; height: 130
        Caps { x: 6; y: 0; text: root.t("COMPUTER · %1", cr.scores[1]) + (cr.dealer === 1 && cr.phase < 3 ? " · " + root.t("DEALER") : ""); color: cr.phase === 1 && cr.peg && cr.peg.turn === 1 ? root.accent : "#555" }
        Repeater {
            model: cr.countOpen ? cr.compShow : cr.compCount
            Card { x: cr.compX(index, cr.countOpen ? cr.compShow.length : cr.compCount); y: 26
                   s: 0.6; up: cr.countOpen
                   rank: cr.countOpen ? modelData.r : 1
                   suit: cr.countOpen ? modelData.s : 0 }
        }
    }

    // peg board: 121 holes in three rows, you in black, the computer in red
    Rectangle {
        id: board; anchors.top: compRow.bottom; anchors.topMargin: 6; width: 858; height: 130; radius: 14; color: "white"; border.color: "#333"; border.width: 2
        Repeater { model: 121
            Rectangle { x: cr.holeX(index); y: cr.holeY(index); width: 8; height: 8; radius: 4; color: "#888" } }
        Rectangle { visible: cr.scores[0] > 0; width: 22; height: 22; radius: 11; color: "black"; border.color: "white"; border.width: 2
                    x: cr.holeX(Math.min(120, cr.scores[0])) - 11; y: cr.holeY(Math.min(120, cr.scores[0])) - 11 }
        Rectangle { visible: cr.scores[1] > 0; width: 22; height: 22; radius: 11; color: root.accent; border.color: "white"; border.width: 2
                    x: cr.holeX(Math.min(120, cr.scores[1])) - 2; y: cr.holeY(Math.min(120, cr.scores[1])) - 2 }
    }
    Caps { anchors.left: board.left; anchors.leftMargin: 6; anchors.top: board.bottom; anchors.topMargin: 4; text: root.t("YOU %1", cr.scores[0]) + (cr.dealer === 0 && cr.phase < 3 ? " · " + root.t("DEALER") : ""); color: cr.phase === 1 && cr.peg && cr.peg.turn === 0 ? root.accent : "#333" }
    Caps { anchors.right: board.right; anchors.top: board.bottom; anchors.topMargin: 4; text: root.t("GOAL 121"); color: "#777" }

    // the table
    Rectangle {
        id: felt; anchors.top: board.bottom; anchors.topMargin: 36; width: 858; height: 640; radius: 30; color: "#d3e9d8"; border.color: "#0f5c2a"; border.width: 3
        Serif { x: 24; y: 14; width: 640; height: 130; wrapMode: Text.WordWrap; verticalAlignment: Text.AlignVCenter; text: cr.msg; font.pixelSize: root.fs(28) }

        // pegging: cards played so far and the count
        Row { visible: cr.phase === 1; x: 40; y: 170; spacing: 6
            Repeater { model: cr.peg ? cr.peg.series : []
                Card { rank: modelData.r; suit: modelData.s; s: 0.75 } } }
        Serif { visible: cr.phase === 1; x: 40; y: 360; width: 778; horizontalAlignment: Text.AlignHCenter; text: root.t("Count: %1 of 31", cr.peg ? cr.peg.total : 0); font.pixelSize: root.fs(44); font.weight: Font.DemiBold }

        // starter card
        Card { visible: cr.cut !== null && cr.phase > 0; x: 730; y: 14; s: 0.7; rank: cr.cut ? cr.cut.r : 1; suit: cr.cut ? cr.cut.s : 0 }
        Caps { visible: cr.cut !== null && cr.phase > 0; x: 716; y: 136; width: 120; horizontalAlignment: Text.AlignHCenter; text: root.t("STARTER"); color: "#555"; font.pixelSize: root.fs(16) }
        Caps { visible: cr.phase === 1; x: 40; y: 420; width: 500; text: cr.dealer === 0 ? root.t("CRIB: %1 CARDS · YOURS", cr.crib.length) : root.t("CRIB: %1 CARDS · THE COMPUTER'S", cr.crib.length); color: "#555"; font.pixelSize: root.fs(16) }

        // counting breakdown
        Item {
            visible: cr.phase === 2 && cr.counts.length > 0
            x: 40; y: 170; width: 778; height: 450
            Serif { id: ctitle; width: 778; font.pixelSize: root.fs(36); font.weight: Font.DemiBold; text: cr.counts.length ? root.t(cr.counts[Math.min(cr.cp, 2)].title) : "" }
            Column { id: parts; y: 56; width: 778; spacing: 4
                Repeater {
                    model: cr.counts.length && cr.cp < 3 ? cr.counts[cr.cp].res.parts : []
                    Row { width: 778; height: 34
                        Serif { width: 680; text: root.t(modelData.label); font.pixelSize: root.fs(25); elide: Text.ElideRight }
                        Serif { width: 98; horizontalAlignment: Text.AlignRight; text: "+" + modelData.pts; font.pixelSize: root.fs(25); font.weight: Font.DemiBold } } } }
            Serif { x: 0; y: 60 + (cr.counts.length && cr.cp < 3 ? cr.counts[cr.cp].res.parts.length : 0) * 38 + 10; width: 778; horizontalAlignment: Text.AlignRight
                    visible: cr.cp < 3; text: root.t("Total: %1", cr.counts.length && cr.cp < 3 ? cr.counts[cr.cp].res.total : 0); font.pixelSize: root.fs(36); font.weight: Font.DemiBold }
            Serif { anchors.top: parent.top; anchors.topMargin: 60; width: 778; visible: cr.cp >= 3; wrapMode: Text.WordWrap
                    text: root.t("Every hand has been counted. Tap Next hand to deal again."); font.pixelSize: root.fs(28) }
        }
    }

    // your hand
    Item {
        id: myRow; anchors.top: felt.bottom; anchors.topMargin: 22; width: 858; height: 200
        Repeater { model: cr.myCards
            Card { x: cr.cardX(index, cr.myCards.length); y: cr.phase === 0 && cr.picks.indexOf(index) >= 0 ? 0 : 24
                   rank: modelData.r; suit: modelData.s; s: 1.0
                   picked: cr.phase === 0 && cr.picks.indexOf(index) >= 0
                   opacity: cr.phase === 1 && cr.legalMine.indexOf(modelData) < 0 ? 0.4 : 1
                   MouseArea { anchors.fill: parent; onClicked: {
                       if (cr.phase === 0) cr.togglePick(index)
                       else if (cr.phase === 1 && cr.legalMine.indexOf(modelData) >= 0) cr.playPeg(0, modelData) } } } }
    }
    Caps { anchors.top: myRow.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter; color: "#555"
           text: cr.phase === 0 ? root.t("TAP 2 CARDS TO THROW THEM INTO THE CRIB") : (cr.phase === 1 ? (cr.peg && cr.peg.turn !== 0 ? root.t("THE COMPUTER IS PLAYING…") : (cr.legalMine.length ? root.t("TAP A CARD TO PLAY IT") : root.t("NO CARD FITS"))) : "") }

    NewBtn { anchors.top: myRow.bottom; anchors.topMargin: 60; anchors.left: parent.left; width: 300; caption: root.t("New game"); busy: cr.handNo > 0 && cr.phase < 3; onConfirmed: cr.newGame() }
    Btn { anchors.top: myRow.bottom; anchors.topMargin: 60; anchors.right: parent.right; width: 420; filled: cr.phase === 2 || cr.picks.length === 2
          visible: cr.phase === 0 || cr.phase === 2
          dim: cr.phase === 0 && cr.picks.length !== 2
          label: cr.phase === 0 ? (cr.picks.length === 2 ? root.t("Throw 2 to the crib") : root.t("Pick %1 more", 2 - cr.picks.length)) : cr.addLabel()
          onClicked: { if (cr.phase === 0) cr.throwCards(); else if (cr.cp < 3) cr.addCount(); else cr.nextHand() } }
}

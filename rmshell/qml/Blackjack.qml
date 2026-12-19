import QtQuick
import "Cards.js" as C
import "HintsCards.js" as HC
Item {
    id: bj
    Bank { id: bank }
    property var shoe: C.deck(6)
    property var player: []
    property var dealer: []
    property int bet: 50
    property int stake: 0
    property int phase: 0              // 0 betting, 1 player turn, 2 done
    property string msg: "Place your bet"     // English (colour logic reads it); shown through root.t
    // t: "Place your bet"
    // t: "Not enough chips for this bet"
    // t: "Bust"
    // t: "Blackjack! +%1"
    // t: "Dealer blackjack"
    // t: "Dealer busts · +%1"
    // t: "You win · +%1"
    // t: "Dealer wins"
    // t: "Push"
    property int wins: 0
    property int losses: 0
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property string hintAct: ""                // "hit" | "stand" | "double": the button the hint points at
    property string hintText: ""                // English (from HintsCards.js); shown through root.t
    // t: "No hint: place a bet and deal first."
    // t: "Dealer shows %1: stand on %2. The dealer is likely to bust."
    // t: "Dealer shows %1: stand on %2. It is already a strong hand."
    // t: "Dealer shows %1: stand on %2."
    // t: "Dealer shows %1: double on %2. It is your best chance to win, so put more on it and take one card."
    // t: "Dealer shows %1: hit %2. One more card can't bust you and %3 is too low to stand on."
    // t: "Dealer shows %1: hit %2. The dealer probably ends on 17 or better, so %3 is not enough."
    // t: "Dealer shows %1: hit %2. The dealer is not likely enough to bust on a %3 for a %4 to stand."
    property int hints: 0
    function clearHint() { hintAct = ""; hintText = ""; hintT.stop() }
    function showHint() {
        if (hintText !== "") { hintT.restart(); return }
        if (phase !== 1) { hintText = "No hint: place a bet and deal first."; hintT.restart(); return }
        var r = HC.blackjack(player, dealer[0], player.length === 2 && bank.chips >= stake)
        hintAct = r.act; hintText = r.reason; hints++; hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: bj.clearHint() }
    Timer { interval: 500; running: root.page.indexOf("#hint") > 0; onTriggered: { if (bj.phase === 0) bj.deal(); bj.showHint() } }
    function draw() { if (shoe.length < 60) shoe = C.deck(6); var s = shoe.slice(); var c = s.pop(); shoe = s; return c }
    function total(h) { var t = 0, aces = 0; for (var i = 0; i < h.length; i++) { var v = Math.min(10, h[i].r); if (h[i].r === 1) { aces++; v = 11 } t += v }
                        while (t > 21 && aces) { t -= 10; aces-- } return t }
    function soft(h) { var t = 0, aces = 0; for (var i = 0; i < h.length; i++) { t += Math.min(10, h[i].r); if (h[i].r === 1) aces++ } return aces > 0 && t + 10 <= 21 }
    function deal() {
        if (bank.chips < bet) { msg = "Not enough chips for this bet"; return }
        clearHint(); hints = 0
        stake = bet; bank.add(-bet)
        player = [draw(), draw()]; dealer = [draw(), draw()]; phase = 1; msg = ""
        if (total(player) === 21 || total(dealer) === 21) finish()
    }
    function hit() { clearHint(); var p = player.slice(); p.push(draw()); player = p; if (total(p) > 21) finish(); else if (total(p) === 21) stand() }
    function stand() { clearHint(); finish() }
    function doubleDown() { if (bank.chips < stake || player.length !== 2) return; clearHint(); bank.add(-stake); stake *= 2; var p = player.slice(); p.push(draw()); player = p; finish() }
    function finish() {
        var p = total(player), pbj = p === 21 && player.length === 2
        var d = dealer.slice()
        if (p <= 21 && !pbj) { while (total(d) < 17) d.push(draw()) }
        dealer = d
        var dt = total(d), dbj = dt === 21 && d.length === 2
        var pay = 0
        if (p > 21) { msg = "Bust"; losses++ }
        else if (pbj && !dbj) { pay = Math.floor(stake * 2.5); msg = "Blackjack! +" + Math.floor(stake * 1.5); wins++ }
        else if (dbj && !pbj) { msg = "Dealer blackjack"; losses++ }
        else if (dt > 21) { pay = stake * 2; msg = "Dealer busts · +" + stake; wins++ }
        else if (p > dt) { pay = stake * 2; msg = "You win · +" + stake; wins++ }
        else if (p < dt) { msg = "Dealer wins"; losses++ }
        else { pay = stake; msg = "Push" }
        if (pay) bank.add(pay)
        phase = 2
    }
    AppHeader { id: hd; title: root.t("Blackjack"); note: root.t("%1 CHIPS", bank.chips) + (bj.hints > 0 ? " · " + (bj.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", bj.hints)) : "") }
    Rectangle {
        id: table; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: 1000; radius: 30; color: "#d3e9d8"; border.width: 3; border.color: "#0f5c2a"
        Caps { x: 30; y: 26; text: bj.phase === 2 ? root.t("DEALER · %1", bj.total(bj.dealer)) : bj.dealer.length ? root.t("DEALER · %1 SHOWING", bj.dealer[0].r === 1 ? 11 : Math.min(10, bj.dealer[0].r)) : root.t("DEALER"); color: "#666" }
        Row { x: 30; y: 66; spacing: -40
            Repeater { model: bj.dealer; Card { rank: modelData.r; suit: modelData.s; up: bj.phase === 2 || index === 0; s: 1.35 } } }
        Text { anchors.centerIn: parent; text: root.t(bj.msg); font.family: root.serif; font.pixelSize: root.fs(64); font.weight: Font.DemiBold
               color: bj.msg.indexOf("+") >= 0 ? "#178a3c" : (bj.msg === "Bust" || bj.msg.indexOf("Dealer") === 0 && bj.msg.indexOf("busts") < 0) ? root.accent : "black" }
        Text { visible: bj.hintText !== ""; anchors.horizontalCenter: parent.horizontalCenter; y: 400; width: 780; height: 200; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
               text: root.t(bj.hintText); font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.DemiBold; color: root.accent }
        Caps { x: 30; y: 650; text: (bj.player.length ? (bj.soft(bj.player) && bj.total(bj.player) < 21 ? root.t("YOU · %1 SOFT", bj.total(bj.player)) : root.t("YOU · %1", bj.total(bj.player))) : root.t("YOU")) + (bj.stake && bj.phase ? "   ·   " + root.t("BET %1", bj.stake) : ""); color: "#666" }
        Row { x: 30; y: 690; spacing: -40
            Repeater { model: bj.player; Card { rank: modelData.r; suit: modelData.s; s: 1.35 } } }
    }
    Row {
        id: betRow; anchors.top: table.bottom; anchors.topMargin: 24; spacing: 12; visible: bj.phase !== 1
        Caps { width: 100; anchors.verticalCenter: parent.verticalCenter; text: root.t("BET") }
        Repeater { model: [10, 25, 50, 100, 250]
            Btn { width: 136; height: 84; size: 28; label: modelData; filled: bj.bet === modelData; dim: bank.chips < modelData; onClicked: bj.bet = modelData } }
    }
    Row {
        anchors.top: betRow.bottom; anchors.topMargin: 18; spacing: 18
        Btn { visible: bj.phase !== 1 && bank.chips >= 10; width: 858; filled: true; size: 36; label: root.t("Deal · %1", bj.bet); onClicked: bj.deal() }
        Btn { visible: bj.phase !== 1 && bank.chips < 10; width: 858; size: 32; label: root.t("Out of chips · refill 1000"); onClicked: bank.add(1000 - bank.chips) }
    }
    Row {
        anchors.top: table.bottom; anchors.topMargin: 24; spacing: 18; visible: bj.phase === 1
        Btn { width: bj.hintsOn ? 200 : 274; height: 200; filled: true; size: 40; label: root.t("Hit##blackjack"); onClicked: bj.hit()
              Rectangle { visible: bj.hintAct === "hit"; anchors.fill: parent; anchors.margins: -8; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { width: bj.hintsOn ? 200 : 274; height: 200; size: 40; label: root.t("Stand##blackjack"); onClicked: bj.stand()
              Rectangle { visible: bj.hintAct === "stand"; anchors.fill: parent; anchors.margins: -8; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { width: bj.hintsOn ? 200 : 274; height: 200; size: 40; label: root.t("Double##blackjack"); dim: bj.player.length !== 2 || bank.chips < bj.stake; onClicked: bj.doubleDown()
              Rectangle { visible: bj.hintAct === "double"; anchors.fill: parent; anchors.margins: -8; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { visible: bj.hintsOn; width: 200; height: 200; size: 40; label: root.t("Hint"); onClicked: bj.showHint() }
    }
    Caps { anchors.bottom: parent.bottom; width: 858; wrapMode: Text.WordWrap; font.letterSpacing: 1.5; text: root.t("6 DECKS · DEALER STANDS ON SOFT 17 · BLACKJACK PAYS 3:2") + "   ·   " + root.t("%1 W  %2 L", bj.wins, bj.losses); color: "#999"; font.pixelSize: root.fs(18) }
}

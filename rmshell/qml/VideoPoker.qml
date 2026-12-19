import QtQuick
import "Cards.js" as C
import "HintsPoker.js" as HP
Item {
    id: vp
    Bank { id: bank }
    property var deck: []
    property var hand: []
    property var hold: [false, false, false, false, false]
    property int bet: 5
    property int phase: 0              // 0 ready, 1 holding, 2 shown
    property int lastCat: -1
    property int lastWin: 0
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property var hintHold: [false, false, false, false, false]   // cards the hint says to keep
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintHold = [false, false, false, false, false]; hintText = ""; hintT.stop() }
    function showHint() {
        if (hintText !== "") { hintT.restart(); return }
        if (phase !== 1) { hintText = root.t("No hint: deal a hand first."); hintT.restart(); return }
        var r = HP.hint(hand, bet)
        hintHold = r.hold; hintText = root.t(r.reason); hints++; hintT.restart()
    }
    // pieces HintsPoker.js describe() puts into its hint sentences (the filled-in parts are looked up too):
    // t: "a royal flush"  // t: "a straight flush"  // t: "four of a kind"  // t: "a full house"  // t: "a flush"  // t: "a straight"
    // t: "three of a kind"  // t: "two pair"  // t: "a pair"  // t: "a high pair of %1"  // t: "a low pair of %1"
    // t: "%1 to a royal flush"  // t: "%1 to a straight flush"  // t: "four to a flush"  // t: "%1 suited cards"  // t: "four to a straight"
    // t: "a single high card"  // t: "%1 high cards"
    // t: "twos"  // t: "threes"  // t: "fours"  // t: "fives"  // t: "sixes"  // t: "sevens"  // t: "eights"  // t: "nines"  // t: "tens"
    // t: "jacks"  // t: "queens"  // t: "kings"  // t: "aces"
    Timer { id: hintT; interval: 8000; onTriggered: vp.clearHint() }
    Timer { interval: 500; running: root.page.indexOf("#hint") > 0; onTriggered: { if (vp.phase === 0) vp.deal(); vp.showHint() } }
    // Jacks or Better, 9/6 full pay
    readonly property var pays: [[root.t("Royal flush"), 9, 250], [root.t("Straight flush"), 8, 50], [root.t("Four of a kind"), 7, 25], [root.t("Full house"), 6, 9], [root.t("Flush"), 5, 6],
                                 [root.t("Straight"), 4, 4], [root.t("Three of a kind"), 3, 3], [root.t("Two pair"), 2, 2], [root.t("Jacks or better"), 1, 1]]
    function payCat(cards) {
        var sc = C.eval5(cards), cat = C.category(sc)
        if (cat === 1) { var v = cards.map(function(c) { return c.r === 1 ? 14 : c.r }); var pr = 0
            for (var i = 0; i < 5; i++) for (var j = i + 1; j < 5; j++) if (v[i] === v[j]) pr = v[i]
            return pr >= 11 ? 1 : 0 }
        return cat
    }
    function deal() {
        if (bank.chips < bet) return
        clearHint(); hints = 0; bank.add(-bet); var d = C.deck(1); hand = d.splice(0, 5); deck = d; hold = [false, false, false, false, false]; phase = 1; lastCat = payCat(hand); lastWin = 0
    }
    function drawCards() {
        clearHint()
        var d = deck.slice(), h = hand.slice()
        for (var i = 0; i < 5; i++) if (!hold[i]) h[i] = d.pop()
        hand = h; deck = d; phase = 2
        lastCat = payCat(h)
        var row = pays.filter(function(p) { return p[1] === lastCat })[0]
        lastWin = row ? (lastCat === 9 && bet === 5 ? 4000 : row[2] * bet) : 0
        if (lastWin) bank.add(lastWin)
    }
    AppHeader { id: hd; title: root.t("Video Poker"); note: root.t("%1 CHIPS", bank.chips) + (vp.hints > 0 ? " · " + (vp.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", vp.hints)) : "") }
    Column {
        id: table; anchors.top: hd.bottom; anchors.topMargin: 10
        Repeater {
            model: vp.pays
            Item { id: payRow; width: 858; height: 50
                   readonly property var row: modelData
                   readonly property bool hit: vp.phase > 0 && vp.lastCat === modelData[1]
                   Rectangle { anchors.fill: parent; color: parent.hit ? "black" : "transparent" }
                   Rectangle { width: parent.width; height: 1; color: "#ddd"; anchors.bottom: parent.bottom }
                   Serif { x: 14; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; font.pixelSize: root.fs(30); color: parent.hit ? "white" : "black" }
                   Row { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                         Repeater { model: 5
                            Text { width: 100; horizontalAlignment: Text.AlignRight; font.family: root.sans; font.pixelSize: root.fs(24)
                                   font.weight: index + 1 === vp.bet ? Font.Bold : Font.Normal
                                   color: payRow.hit ? "white" : index + 1 === vp.bet ? root.accent : "#777"
                                   text: payRow.row[1] === 9 && index === 4 ? 4000 : payRow.row[2] * (index + 1) } } } }
        }
    }
    Text { id: result; anchors.top: table.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter
           font.family: root.serif; font.pixelSize: root.fs(60); font.weight: Font.DemiBold; color: vp.lastWin ? "#178a3c" : "black"
           text: vp.phase === 0 ? root.t("Jacks or Better") : vp.phase === 1 ? root.t("Tap the cards to hold") : vp.lastWin ? root.t("Win %1", vp.lastWin) : root.t("No win") }
    Row {
        id: cards; anchors.top: result.bottom; anchors.topMargin: 30; spacing: 14
        Repeater {
            model: vp.hand.length ? vp.hand : [null, null, null, null, null]
            Column { spacing: 10
                Card { rank: modelData ? modelData.r : 1; suit: modelData ? modelData.s : 0; up: modelData !== null; s: 1.33; picked: vp.hold[index]
                       Rectangle { visible: vp.hintHold[index]; anchors.fill: parent; anchors.margins: -8; radius: 18; color: "transparent"; border.width: 6; border.color: "black" }
                       MouseArea { anchors.fill: parent; onClicked: if (vp.phase === 1) { vp.clearHint(); var h = vp.hold.slice(); h[index] = !h[index]; vp.hold = h } } }
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: vp.hold[index] ? root.t("HELD") : vp.hintHold[index] ? root.t("HOLD") : " "; color: root.accent } }
        }
    }
    Serif { anchors.top: cards.bottom; anchors.topMargin: 16; width: 858; height: 110; visible: vp.hintText !== ""; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
            text: vp.hintText; font.pixelSize: root.fs(30); color: root.accent }
    Row {
        anchors.bottom: parent.bottom; spacing: 18
        Btn { width: vp.hintsOn && vp.phase === 1 ? 180 : 200; label: root.t("Bet %1", vp.bet); dim: vp.phase === 1; onClicked: if (vp.phase !== 1) vp.bet = vp.bet % 5 + 1 }
        Btn { visible: vp.hintsOn && vp.phase === 1; width: 180; label: root.t("Hint"); onClicked: vp.showHint() }
        Btn { visible: bank.chips >= vp.bet || vp.phase === 1; width: vp.hintsOn && vp.phase === 1 ? 462 : 640; filled: true; size: 36; label: vp.phase === 1 ? root.t("Draw") : root.t("Deal"); onClicked: vp.phase === 1 ? vp.drawCards() : vp.deal() }
        Btn { visible: bank.chips < vp.bet && vp.phase !== 1; width: 640; size: 30; label: root.t("Refill 1000 chips"); onClicked: bank.add(1000 - bank.chips) }
    }
}

import QtQuick
import "LiarsLib.js" as LL
import "HintsDice.js" as HD
Item {
    id: ld
    property var dice: [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]   // hidden dice per seat
    property int cur: 0                // seat whose turn it is
    property var bid: null             // {q, f, by} current bid
    property string phase: "play"      // play | reveal | over
    property int starter: 0
    property string msg: ""
    property int wins: 0
    property int losses: 0
    property int bq: 1                 // bid builder quantity
    property int bf: 1                 // bid builder face
    readonly property var names: ["You", "Rook", "Mira", "Dax"]
    readonly property bool myTurn: phase === "play" && cur === 0
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property string hintAct: ""                // "bid" | "liar": the button the hint points at
    property int hintFace: 0                   // face the hinted bid is on
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintAct = ""; hintFace = 0; hintText = ""; hintT.stop() }
    function showHint() {
        if (hintText !== "") { hintT.restart(); return }
        if (!myTurn) { hintText = "No hint: wait for your turn."; hintT.restart(); return }
        // hintText stays English and is translated where it is shown; HD.liars reasons (HintsDice.js):
        // t: "No hint: wait for your turn."
        // t: "Call Liar: %1 %2 is true only about %3 of the time given the dice you can see."
        // t: "Open with %1 %2: you hold %3 and the other %4 dice should add about %5, so it is about %6 likely."
        // t: "Bid %1 %2: about %3 likely with the dice you hold. The current bid of %4 %5 is only about %6."
        var r = HD.liars(LL, bid, dice[0], totalDice())
        hintAct = r.act; hintText = r.reason; hints++
        if (r.act === "bid") { bq = r.q; bf = r.f; hintFace = r.f }
        hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: ld.clearHint() }
    Timer { interval: 600; repeat: true; running: root.page.indexOf("#hint") > 0 && ld.hints === 0; onTriggered: if (ld.myTurn) ld.showHint() }

    function totalDice() { var t = 0; for (var p = 0; p < dice.length; p++) t += dice[p].length; return t }
    // t: "ones"
    // t: "twos"
    // t: "threes"
    // t: "fours"
    // t: "fives"
    // t: "sixes"
    // t: "You"
    function faceName(f) { return ["", "ones", "twos", "threes", "fours", "fives", "sixes"][f] }
    function save() { sys.writeData("liarsdice", JSON.stringify({ wins: wins, losses: losses })) }
    function rerollAll() {
        var d = [];
        for (var p = 0; p < dice.length; p++) {
            var a = [];
            for (var i = 0; i < dice[p].length; i++) a.push(1 + Math.floor(Math.random() * 6));
            d.push(a);
        }
        dice = d
    }
    function suggestBuilder() {
        // default the builder to the smallest legal bid
        var bestQ = 999, bestF = 1, tot = totalDice();
        for (var f = 1; f <= 6; f++) {
            var q = LL.minQty(f, bid);
            if (q <= tot && q < bestQ) { bestQ = q; bestF = f }
        }
        bq = Math.min(bestQ, Math.max(1, tot)); bf = bestF
    }
    function newRound(first) {
        clearHint(); rerollAll(); bid = null; phase = "play"; cur = first; msg = ""
        suggestBuilder()
        if (cur !== 0) bt.restart()
    }
    function startGame() { hints = 0; msg = root.t("New game. Roll and bid."); newRound(0) }
    function nextRound() {
        if (phase === "over") { startGame(); return }
        newRound(starter)
    }
    function submit(q, f, p) {
        clearHint()
        bid = { q: q, f: f, by: p }
        msg = root.t("%1 bids %2 %3", root.t(names[p]), q, root.t(faceName(f)))
        cur = LL.nextAlive(dice, p)
        suggestBuilder()
        if (cur !== 0) bt.restart()
    }
    function challenge() {
        if (bid === null) return
        clearHint()
        var caller = cur, r = LL.reveal(dice, bid)
        var loser = r.bidderRight ? caller : bid.by
        var head = root.t("%1 calls liar! %2 bid %3 %4. There are %5.", root.t(names[caller]), root.t(names[bid.by]), bid.q, root.t(faceName(bid.f)), r.actual) + " "
        dice = dice.map(function (a, i) { return i === loser ? a.slice(0, -1) : a })
        msg = head + (r.bidderRight ? root.t("The bid was true, %1 loses a die.", root.t(names[caller])) : root.t("The bid was false, %1 loses a die.", root.t(names[bid.by])))
        if (dice[loser].length === 0) msg += " " + root.t("%1 is out.", root.t(names[loser]))
        cur = caller
        if (dice[0].length === 0) { phase = "over"; losses++; msg = msg + " " + root.t("You are out.") ; save(); return }
        var others = 0; for (var p = 1; p < dice.length; p++) if (dice[p].length) others++
        if (others === 0) { phase = "over"; wins++; msg = msg + " " + root.t("You win the game."); save(); return }
        phase = "reveal"
        starter = dice[loser].length ? loser : LL.nextAlive(dice, loser)
    }
    function botAct() {
        if (phase !== "play" || cur === 0) return
        var d = LL.decide(bid, dice[cur], totalDice(), Math.random())
        if (d.act === "liar") challenge()
        else submit(d.q, d.f, cur)
    }
    function pickFace(f) {
        bf = f
        if (!LL.legal(bq, bf, bid)) bq = Math.min(totalDice(), LL.minQty(f, bid))
    }
    function plus() { bq = Math.min(totalDice(), bq + 1) }
    function minus() { bq = Math.max(1, bq - 1) }
    function placeBid() {
        if (!LL.legal(bq, bf, bid)) { msg = root.t("Raise the quantity, or the same quantity with a higher face"); return }
        submit(bq, bf, 0)
    }

    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("liarsdice") || "{}"); wins = o.wins || 0; losses = o.losses || 0 } catch (e) {}
        startGame()
    }
    Timer { id: bt; interval: 1100; repeat: false; onTriggered: ld.botAct() }

    AppHeader { id: hd; title: root.t("Liar's Dice"); note: ld.phase === "over" && ld.hints > 0 ? (ld.hints === 1 ? root.t("%1 WON · %2 LOST · 1 HINT", ld.wins, ld.losses) : root.t("%1 WON · %2 LOST · %3 HINTS", ld.wins, ld.losses, ld.hints)) : root.t("%1 WON · %2 LOST", ld.wins, ld.losses) }

    // Seats
    Repeater {
        model: 4
        Rectangle {
            readonly property int seat: index
            x: 0; y: 130 + index * 58; width: 858; height: 52; radius: 10; border.width: 2; border.color: "black"
            color: ld.cur === seat && ld.phase === "play" ? "#fbe8bf" : "white"
            Caps { x: 24; anchors.verticalCenter: parent.verticalCenter; text: root.t(ld.names[seat]).toUpperCase(); color: ld.dice[seat].length ? "black" : "#aaa" }
            Caps { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; color: "#666"
                   text: ld.dice[seat].length ? (ld.dice[seat].length === 1 ? root.t("1 DIE") : root.t("%1 DICE", ld.dice[seat].length)) : root.t("OUT") }
        }
    }

    // Current bid
    Item {
        x: 0; y: 370; width: 858; height: 130
        Row {
            anchors.centerIn: parent; spacing: 24; visible: ld.bid !== null
            Text { anchors.verticalCenter: parent.verticalCenter; text: ld.bid ? ld.bid.q : ""; font.family: root.serif; font.pixelSize: root.fs(120); font.weight: Font.DemiBold }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "×"; font.family: root.sans; font.pixelSize: root.fs(80) }
            Die { anchors.verticalCenter: parent.verticalCenter; width: 110; height: 110; v: ld.bid ? ld.bid.f : 0 }
        }
        Text { anchors.centerIn: parent; visible: ld.bid === null; text: root.t("No bid yet"); font.family: root.serif; font.pixelSize: root.fs(56); color: "#555" }
    }

    Text { x: 29; y: 510; width: 800; height: 140; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
           text: ld.hintText !== "" ? root.t(ld.hintText) : ld.msg; font.family: root.serif; font.pixelSize: root.fs(30); color: ld.hintText !== "" ? root.accent : "black" }
    Btn { x: 279; y: 780; width: 300; height: 90; size: 32; label: root.t("Hint"); visible: ld.hintsOn && ld.myTurn; onClicked: ld.showHint() }

    // Other seats' dice, revealed after a challenge
    Repeater {
        model: 3
        Item {
            readonly property int seat: index + 1
            x: 24; y: 660 + index * 74; width: 810; height: 70; visible: ld.phase !== "play"
            Caps { anchors.verticalCenter: parent.verticalCenter; width: 200; text: root.t(ld.names[seat]).toUpperCase() }
            Row {
                x: 220; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                Repeater { model: ld.dice[seat]; Die { width: 56; height: 56; v: modelData; held: ld.bid !== null && modelData === ld.bid.f } }
            }
        }
    }

    // Your dice
    Row {
        x: 79; y: 900; spacing: 25
        Repeater { model: ld.dice[0]; Die { width: 120; height: 120; v: modelData } }
    }
    Caps { x: 0; y: 1040; width: 858; horizontalAlignment: Text.AlignHCenter; color: "#777"; visible: !ld.myTurn && ld.phase === "play"
           text: root.t("%1 IS THINKING...", root.t(ld.names[ld.cur]).toUpperCase()) }

    // Bidding controls
    Row {
        x: 6; y: 1040; spacing: 12; visible: ld.myTurn
        Repeater { model: 6
            Btn { width: 131; height: 110; size: 48; label: "" + (index + 1); filled: ld.bf === index + 1; onClicked: { ld.clearHint(); ld.pickFace(index + 1) }
                  Rectangle { visible: ld.hintFace === index + 1; anchors.fill: parent; anchors.margins: -5; radius: 18; color: "transparent"; border.width: 6; border.color: root.accent } } }
    }
    Item {
        x: 0; y: 1170; width: 858; height: 110; visible: ld.myTurn
        Btn { x: 110; width: 120; height: 110; size: 60; label: "−"; onClicked: { ld.clearHint(); ld.minus() } }
        Text { x: 330; width: 198; height: 110; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
               text: ld.bq; font.family: root.serif; font.pixelSize: root.fs(96); font.weight: Font.DemiBold }
        Btn { x: 628; width: 120; height: 110; size: 60; label: "+"; onClicked: { ld.clearHint(); ld.plus() } }
    }
    Item {
        x: 0; y: 1300; width: 858; height: 110; visible: ld.myTurn
        Btn { x: 0; width: 420; height: 110; size: 42; filled: true; label: root.t("Bid %1 × %2", ld.bq, ld.bf); dim: !LL.legal(ld.bq, ld.bf, ld.bid)
              onClicked: ld.placeBid()
              Rectangle { visible: ld.hintAct === "bid"; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { x: 438; width: 420; height: 110; size: 42; label: root.t("Liar!"); dim: ld.bid === null; onClicked: ld.challenge()
              Rectangle { visible: ld.hintAct === "liar"; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
    }
    Btn { visible: ld.phase !== "play"; x: 0; y: 1170; width: 858; height: 110; size: 40; filled: true
          label: ld.phase === "over" ? root.t("New game") : root.t("Next round"); onClicked: ld.nextRound() }
}

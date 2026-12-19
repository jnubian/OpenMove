import QtQuick
import "Spades.js" as S
Item {
    id: sp
    width: 858; height: 1600
    // seats: 0 you (bottom), 1 Ada (left), 2 Bram (across, your partner), 3 Cees (right)
    readonly property var names: ["You", "Ada", "Bram", "Cees"]   // t: "You"
    property var hands: [[], [], [], []]
    property var trick: []                    // [{p, c}]
    property var bids: [-1, -1, -1, -1]       // -1 = not bid yet
    property var nils: [false, false, false, false]
    property var tricks: [0, 0, 0, 0]         // tricks won this hand, by seat
    property var scores: [0, 0]               // by team: team 0 = you and Bram, team 1 = Ada and Cees
    property var bags: [0, 0]
    property int handNo: 0
    property int dealer: 0
    property int leader: 0
    property int turn: 0                      // -1 while a trick is being collected
    property int bidCount: 0
    property bool spadesBroken: false
    property int phase: 0                     // 0 bidding, 1 playing, 2 hand over, 3 game over
    property int myBid: 3
    property bool myNil: false
    property int wins: 0
    property int losses: 0
    property string msg: ""
    readonly property int bidSeat: (dealer + 1 + bidCount) % 4
    readonly property var ok: phase === 1 && turn === 0 ? S.legalPlays(hands[0], trick, spadesBroken) : []

    function seatLine(p) {
        var b = bids[p] < 0 ? "" : (nils[p] ? " · " + root.t("NIL") : " · " + root.t("BID %1", bids[p]))
        return root.t(names[p]).toUpperCase() + b + (phase > 0 ? " · " + root.t("%1 TAKEN", tricks[p]) : "")
    }
    function teamLine(t) {
        if (phase === 0) return ""
        var a = t, b = t + 2
        var contract = (nils[a] ? 0 : bids[a]) + (nils[b] ? 0 : bids[b])
        return root.t("BID %1 · TOOK %2", contract, tricks[a] + tricks[b])
    }
    function save() { sys.writeData("spades", JSON.stringify({ scores: scores, bags: bags, handNo: handNo, wins: wins, losses: losses })) }
    function deal() {
        collect.stop(); bot.stop()
        var d = S.deck(), h = [[], [], [], []]
        for (var i = 0; i < 52; i++) h[i % 4].push(d[i])
        hands = h.map(function(x) { return S.sortHand(x) })
        bids = [-1, -1, -1, -1]; nils = [false, false, false, false]; tricks = [0, 0, 0, 0]
        trick = []; spadesBroken = false; bidCount = 0; phase = 0; myBid = 3; myNil = false; msg = ""
        if (bidSeat !== 0) botBidT.restart()
    }
    function nextHand() { handNo++; dealer = handNo % 4; deal(); save() }
    function newGame() { scores = [0, 0]; bags = [0, 0]; handNo = 0; dealer = 0; deal(); save() }
    function placeBid(p, b, nil) {
        var bb = bids.slice(), nn = nils.slice()
        bb[p] = b; nn[p] = nil; bids = bb; nils = nn
        bidCount++
        if (bidCount >= 4) startPlay()
        else if (bidSeat !== 0) botBidT.restart()
    }
    function startPlay() {
        phase = 1; leader = (dealer + 1) % 4; turn = leader; msg = ""
        if (turn !== 0) bot.restart()
    }
    function play(p, c) {
        var h = hands.map(function(x) { return x.slice() })
        h[p] = h[p].filter(function(x) { return x !== c })
        hands = h
        if (c.s === 0) spadesBroken = true
        trick = trick.concat([{ p: p, c: c }])
        if (trick.length === 4) { turn = -1; collect.restart() }
        else { turn = (p + 1) % 4; if (turn !== 0) bot.restart() }
    }
    function botMove() {
        var p = turn, tm = p % 2
        var contract = (nils[tm] ? 0 : bids[tm]) + (nils[tm + 2] ? 0 : bids[tm + 2])
        var got = tricks[tm] + tricks[tm + 2]
        var ctx = { nil: nils[p], needTricks: got < contract,
                    partnerWinning: trick.length > 0 && S.trickWinner(trick).p === S.partnerOf(p),
                    partnerNil: nils[S.partnerOf(p)] }
        play(p, S.botPlay(hands[p], trick, spadesBroken, ctx))
    }
    function endTrick() {
        var w = S.trickWinner(trick).p
        var tk = tricks.slice(); tk[w] += 1; tricks = tk
        trick = []; leader = w; turn = w
        if (tk[0] + tk[1] + tk[2] + tk[3] === 13) endHand()
        else if (turn !== 0) bot.restart()
    }
    function endHand() {
        var r = S.scoreHand(bids, nils, tricks, bags)
        var sc = [scores[0] + r.pts[0], scores[1] + r.pts[1]]
        var mine = tricks[0] + tricks[2], theirs = tricks[1] + tricks[3]
        scores = sc; bags = r.bags
        var w = S.winner(sc)
        var c0 = (nils[0] ? 0 : bids[0]) + (nils[2] ? 0 : bids[2]), c1 = (nils[1] ? 0 : bids[1]) + (nils[3] ? 0 : bids[3])
        var line = root.t("You and Bram: bid %1, took %2.", c0, mine) + "\n" + root.t("Ada and Cees: bid %1, took %2.", c1, theirs)
        if (w >= 0) {
            phase = 3
            if (w === 0) wins++; else losses++
            msg = (w === 0 ? root.t("You win the game!") : root.t("Ada and Cees win the game")) + "\n" + line
        } else { phase = 2; msg = line }
        save()
    }
    Timer { id: botBidT; interval: 700; onTriggered: { if (sp.phase === 0 && sp.bidSeat !== 0) { var r = S.botBid(sp.hands[sp.bidSeat]); sp.placeBid(sp.bidSeat, r.bid, r.nil) } } }
    Timer { id: bot; interval: 650; onTriggered: if (sp.phase === 1 && sp.turn > 0) sp.botMove() }
    Timer { id: collect; interval: 1300; onTriggered: if (sp.phase === 1 && sp.trick.length === 4) sp.endTrick() }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("spades") || "null")
            if (o) { wins = o.wins || 0; losses = o.losses || 0
                if (o.scores && Math.max(o.scores[0], o.scores[1]) < 500) { scores = o.scores; bags = o.bags || [0, 0]; handNo = o.handNo || 0 } }
        } catch (e) {}
        dealer = handNo % 4
        deal()
    }

    AppHeader { id: hd; title: root.t("Spades"); note: root.t("TO 500 · BIDS & BAGS") + (sp.wins + sp.losses > 0 ? " · " + sp.wins + "-" + sp.losses : "") }
    Row { id: board; anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 0
        Repeater { model: 2
            Column { width: 429
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? root.t("YOU & BRAM") : root.t("ADA & CEES")
                       color: sp.phase === 1 && sp.turn >= 0 && sp.turn % 2 === index ? root.accent : "#777" }
                Serif { anchors.horizontalCenter: parent.horizontalCenter; text: sp.scores[index]; font.pixelSize: root.fs(54); font.weight: Font.DemiBold }
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("BAGS %1 OF 10", sp.bags[index]); color: "#555"; font.pixelSize: root.fs(20) }
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: sp.phase === 0 ? " " : sp.teamLine(index); color: "#555"; font.pixelSize: root.fs(20) } } } }

    Rectangle {
        id: felt; anchors.top: board.bottom; anchors.topMargin: 14; width: 858; height: 720; radius: 30; color: "#d3e9d8"; border.color: "#0f5c2a"; border.width: 3
        Repeater { model: sp.trick
            Card { rank: modelData.c.r; suit: modelData.c.s; s: 1.3
                   x: [351, 40, 351, 662][modelData.p]; y: [370, 235, 100, 235][modelData.p] } }
        Caps { x: 229; y: 12; width: 400; horizontalAlignment: Text.AlignHCenter; text: sp.seatLine(2); color: sp.turn === 2 && sp.phase === 1 ? root.accent : "#333" }
        Caps { x: 10; y: 470; width: 260; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; text: sp.seatLine(1); color: sp.turn === 1 && sp.phase === 1 ? root.accent : "#333" }
        Caps { x: 588; y: 470; width: 260; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; text: sp.seatLine(3); color: sp.turn === 3 && sp.phase === 1 ? root.accent : "#333" }
        Caps { x: 229; y: 600; width: 400; horizontalAlignment: Text.AlignHCenter; text: sp.seatLine(0); color: sp.turn === 0 && sp.phase === 1 ? root.accent : "#333" }

        // computer is bidding
        Caps { visible: sp.phase === 0 && sp.bidSeat !== 0; anchors.horizontalCenter: parent.horizontalCenter; y: 300; text: root.t("%1 is thinking about a bid…", sp.names[sp.bidSeat]); color: "#555" }

        // your bid
        Item {
            visible: sp.phase === 0 && sp.bidSeat === 0
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom
            Caps { anchors.horizontalCenter: parent.horizontalCenter; y: 150; text: root.t("Your bid: how many tricks will you and Bram take?"); font.pixelSize: root.fs(20) }
            Row { anchors.horizontalCenter: parent.horizontalCenter; y: 200; spacing: 16
                Btn { width: 120; size: 48; label: "−"; dim: sp.myBid <= 1 && !sp.myNil; onClicked: { sp.myNil = false; sp.myBid = Math.max(1, sp.myBid - 1) } }
                Serif { width: 170; horizontalAlignment: Text.AlignHCenter; text: sp.myNil ? root.t("Nil") : sp.myBid; font.pixelSize: root.fs(84); font.weight: Font.DemiBold }
                Btn { width: 120; size: 48; label: "+"; dim: sp.myBid >= 13 || sp.myNil; onClicked: { sp.myNil = false; sp.myBid = Math.min(13, sp.myBid + 1) } } }
            Row { anchors.horizontalCenter: parent.horizontalCenter; y: 320; spacing: 16
                Btn { width: 240; label: root.t("Nil"); filled: sp.myNil; onClicked: sp.myNil = !sp.myNil }
                Btn { width: 400; filled: true; label: sp.myNil ? root.t("Bid nil") : root.t("Bid %1", sp.myBid); onClicked: sp.placeBid(0, sp.myNil ? 0 : sp.myBid, sp.myNil) } }
            Caps { anchors.horizontalCenter: parent.horizontalCenter; y: 440; width: 380; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; color: "#555"
                   text: root.t("Nil means you take no tricks at all: +100 if you succeed, −100 if you take one.") }
        }

        // end of a hand or game
        Serif { anchors.centerIn: parent; visible: sp.phase >= 2; width: 760; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: sp.msg; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
    }
    Item {
        id: handBox; anchors.top: felt.bottom; anchors.topMargin: 24; width: 858; height: 200
        Repeater { model: sp.hands[0]
            Card { x: index * Math.min(62, (858 - 114) / Math.max(1, sp.hands[0].length - 1)); y: 30
                   rank: modelData.r; suit: modelData.s; s: 0.95
                   opacity: sp.phase === 1 && sp.turn === 0 && sp.ok.indexOf(modelData) < 0 ? 0.4 : 1
                   MouseArea { anchors.fill: parent; onClicked: { if (sp.phase === 1 && sp.turn === 0 && sp.ok.indexOf(modelData) >= 0) sp.play(0, modelData) } } } }
    }
    NewBtn { anchors.top: handBox.bottom; anchors.topMargin: 30; anchors.left: parent.left; width: 300; caption: root.t("New game"); busy: sp.handNo > 0 && sp.phase < 3; onConfirmed: sp.newGame() }
    Btn { anchors.top: handBox.bottom; anchors.topMargin: 30; anchors.right: parent.right; width: 400; filled: true; visible: sp.phase === 2; label: root.t("Next hand"); onClicked: sp.nextHand() }
}

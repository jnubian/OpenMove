import QtQuick
import "GinRummy.js" as GR
import "HintsCards.js" as HC
Item {
    id: gr
    property int you: 0
    property int bot: 0
    property int hwYou: 0                      // hands won this game
    property int hwBot: 0
    property int wins: 0
    property int losses: 0
    property int handNo: 0
    property string dealer: "b"                // who deals this hand: "p" or "b"
    property var stock: []
    property var disc: []
    property var ph: []
    property var bh: []
    property string phase: "draw"              // offer | draw | discard | result | over
    property bool stockOnly: false             // both passed: non-dealer must draw from the stock
    property bool botPassed: false             // bot passed the upcard in the opening round
    property int sel: -1
    property int takenId: -1
    property string log: ""
    property var res: null
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property string hintText: ""
    property string hintTarget: ""             // "up" | "stock" | "pass" | "discard"
    property int hintBtn: 0                    // which action button the hint points at (1 left, 2 right)
    property int hintCardId: -1
    property int hints: 0
    function clearHint() { hintText = ""; hintTarget = ""; hintBtn = 0; hintCardId = -1; hintT.stop() }
    // hint reasons from HintsCards.js ginHint(), shown via root.t(r.reason):
    // t: "The discard pile is not available: draw from the stock."
    // t: "Take the %1: it fits a meld and lets you discard the %2, so your deadwood drops from %3 to %4."
    // t: "Take the %1: it is low enough to swap for the %2, so your deadwood drops from %3 to %4."
    // t: "Pass: the %1 doesn't fit a meld, so taking it would not lower your deadwood (%2)."
    // t: "Draw from the stock: the %1 doesn't fit a meld, so it would not lower your deadwood (%2)."
    // t: "Discard the %1 and go GIN: it is not in a meld and is worth %2, leaving 0 deadwood. Tap it, then press GIN."
    // t: "Discard the %1 and go GIN: it keeps your melds and your deadwood lowest, leaving 0 deadwood. Tap it, then press GIN."
    // t: "Discard the %1 and knock with %2: it is not in a meld and is worth %3. That is low enough that the bot will rarely undercut you. Tap the card, then press Knock."
    // t: "Discard the %1 and knock with %2: it is not in a meld and is worth %3. The stock is nearly out, so end the hand now. Tap the card, then press Knock."
    // t: "Discard the %1 and knock with %2: it keeps your melds and your deadwood lowest. That is low enough that the bot will rarely undercut you. Tap the card, then press Knock."
    // t: "Discard the %1 and knock with %2: it keeps your melds and your deadwood lowest. The stock is nearly out, so end the hand now. Tap the card, then press Knock."
    // t: "Discard the %1: it is not in a meld and is worth %2, leaving %3 deadwood."
    // t: "Discard the %1: it is not in a meld and is worth %2, leaving %3 deadwood. You could knock, but waiting should lower it."
    // t: "Discard the %1: it keeps your melds and your deadwood lowest, leaving %2 deadwood."
    // t: "Discard the %1: it keeps your melds and your deadwood lowest, leaving %2 deadwood. You could knock, but waiting should lower it."
    function showHint() {
        if (hintText !== "") { hintT.restart(); return }
        if (phase !== "offer" && phase !== "draw" && phase !== "discard") { hintText = root.t("No hint: the hand is over."); hintT.restart(); return }
        var r = HC.ginHint(GR, { phase: phase, hand: ph, up: upc, takenId: takenId, stockLeft: stock.length, stockOnly: stockOnly })
        hintTarget = r.target; hintText = root.t(r.reason); hintCardId = r.cardId !== undefined ? r.cardId : -1
        hintBtn = phase === "offer" ? (r.target === "up" ? 1 : 2) : phase === "draw" ? (r.target === "stock" ? 1 : 2) : (r.knock ? 2 : 1)
        hints++; hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: gr.clearHint() }
    Timer { interval: 500; running: root.page.indexOf("#hint") > 0; onTriggered: gr.showHint() }
    readonly property var arr: GR.arrange(ph)
    readonly property var barr: GR.arrange(bh)
    readonly property int selDw: sel >= 0 && phase === "discard" ? GR.deadwood(ph.filter(function(c) { return c.id !== sel })) : -1
    readonly property int curDw: phase === "discard" ? GR.pickDiscard(ph, -1).dw : arr.dw
    readonly property var upc: disc.length ? disc[disc.length - 1] : null
    readonly property var tints: ["#d6eedc", "#cfe0f7", "#fbe8bf", "#f7d0d2"]
    function nm(c) { return ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][c.r] + ["♠", "♥", "♦", "♣"][c.s] }
    function save() { sys.writeData("ginrummy", JSON.stringify({ wins: wins, losses: losses, you: you, bot: bot, hwYou: hwYou, hwBot: hwBot, handNo: handNo, dealer: dealer })) }
    function newGame() { hints = 0; you = 0; bot = 0; hwYou = 0; hwBot = 0; handNo = 0; dealer = "b"; newHand() }
    function newHand() {
        clearHint()
        var d = GR.fullDeck()
        ph = d.splice(0, 10); bh = d.splice(0, 10); disc = [d.pop()]; stock = d
        handNo++; dealer = dealer === "p" ? "b" : "p"
        sel = -1; takenId = -1; res = null; stockOnly = false; botPassed = false; log = ""
        if (dealer === "p") {                  // bot is non-dealer: it acts first on the upcard
            if (GR.wantsUpcard(bh, upc)) { var u = popDisc(); bh = bh.concat([u]); log = root.t("Bot took the %1.", nm(u)) + " "; botDiscard(u.id, false); phase = "draw" }
            else { botPassed = true; log = root.t("Bot passed on the %1.", nm(upc)) + " "; phase = "offer" }
        } else phase = "offer"
        save()
    }
    function popDisc() { var d = disc.slice(), c = d.pop(); disc = d; return c }
    function takeUp() {
        clearHint()
        var u = disc[disc.length - 1]
        disc = disc.slice(0, disc.length - 1); ph = ph.concat([u]); takenId = u.id; sel = -1; phase = "discard"; log = ""
    }
    function drawStock() {
        clearHint()
        var s = stock.slice(), c = s.pop(); stock = s; ph = ph.concat([c]); takenId = -1; sel = -1
        stockOnly = false; phase = "discard"; log = ""
    }
    function pass() {
        clearHint()
        if (botPassed) { stockOnly = false; botPassed = false; log = root.t("You passed too.") + " "; botTurn(true); return }
        // you are non-dealer and pass: bot may take
        if (GR.wantsUpcard(bh, upc)) { var u = popDisc(); bh = bh.concat([u]); log = root.t("You passed. Bot took the %1.", nm(u)) + " "; botDiscard(u.id, false); phase = "draw" }
        else { log = root.t("Both passed: draw from the stock.") + " "; stockOnly = true; phase = "draw" }
    }
    function drawn() { if (stock.length <= 2) { endHand({ kind: "draw", title: root.t("Stock ran out: hand drawn"), lines: [root.t("Nobody scores. The next hand is dealt by the other player.")] }); return true } return false }
    // bot discards from its 11 cards (never the card just taken from the pile); returns true if bot knocked
    function botDiscard(notId, mayKnock) {
        var pd = GR.pickDiscard(bh, notId), c = bh[pd.i]
        var rest = bh.filter(function(_, q) { return q !== pd.i })
        if (mayKnock && GR.wantsKnock(pd.dw, stock.length)) {
            bh = rest; disc = disc.concat([c])
            var r = GR.showdown(bh, ph)
            resolve(r, "b")
            return true
        }
        bh = rest; disc = disc.concat([c])
        log += root.t("Bot discarded the %1.", nm(c))
        return false
    }
    function botTurn(onlyStock) {
        var took = false
        if (!onlyStock && GR.wantsUpcard(bh, upc)) { var u = popDisc(); bh = bh.concat([u]); took = true; log += root.t("Bot took the %1.", nm(u)) + " "; if (botDiscard(u.id, true)) return }
        else { var s = stock.slice(), c = s.pop(); stock = s; bh = bh.concat([c]); log += root.t("Bot drew from the stock.") + " "; if (botDiscard(-1, true)) return }
        if (drawn()) return
        phase = "draw"
    }
    function discardSel() {
        clearHint()
        if (sel < 0 || sel === takenId) return
        var c = ph.filter(function(x) { return x.id === sel })[0]
        ph = ph.filter(function(x) { return x.id !== sel }); disc = disc.concat([c]); sel = -1; takenId = -1
        log = root.t("You discarded the %1.", nm(c)) + " "
        if (drawn()) return
        botTurn(false)
    }
    function knock() {
        clearHint()
        if (sel < 0 || sel === takenId || selDw < 0 || selDw > 10) return
        var c = ph.filter(function(x) { return x.id === sel })[0]
        ph = ph.filter(function(x) { return x.id !== sel }); disc = disc.concat([c]); sel = -1; takenId = -1
        resolve(GR.showdown(ph, bh), "p")
    }
    function resolve(r, knocker) {
        var me = knocker === "p", nl = r.laid.length
        var lines = [], title, pPts = 0, bPts = 0
        var laid = nl ? (me ? (nl === 1 ? root.t("Bot laid off 1 card onto the melds.") : root.t("Bot laid off %1 cards onto the melds.", nl))
                            : (nl === 1 ? root.t("You laid off 1 card onto the melds.") : root.t("You laid off %1 cards onto the melds.", nl))) + " " : ""
        if (r.kind === "gin") {
            title = me ? root.t("You go GIN!") : root.t("Bot goes GIN!")
            lines = [me ? root.t("You have 0 deadwood; Bot is left with %1.", r.odw) : root.t("Bot has 0 deadwood; you are left with %1.", r.odw), root.t("Gin bonus 20 + %1 = %2 points.", r.odw, r.pts)]
            if (knocker === "p") pPts = r.pts; else bPts = r.pts
        } else if (r.kind === "knock") {
            title = me ? root.t("You knock with %1", r.kdw) : root.t("Bot knocks with %1", r.kdw)
            lines = [laid + (me ? root.t("Bot ends with %1 deadwood.", r.odw) : root.t("You end with %1 deadwood.", r.odw)), me ? root.t("You win the difference: %1 points.", r.pts) : root.t("Bot wins the difference: %1 points.", r.pts)]
            if (knocker === "p") pPts = r.pts; else bPts = r.pts
        } else {
            title = root.t("UNDERCUT!")
            lines = [me ? root.t("You knocked with %1 but Bot has only %2 after laying off.", r.kdw, r.odw) : root.t("Bot knocked with %1 but you have only %2 after laying off.", r.kdw, r.odw),
                     me ? root.t("Bot scores 25 + %1 = %2 points.", r.kdw - r.odw, r.pts) : root.t("You score 25 + %1 = %2 points.", r.kdw - r.odw, r.pts)]
            if (knocker === "p") bPts = r.pts; else pPts = r.pts
        }
        if (pPts > 0) hwYou++
        if (bPts > 0) hwBot++
        you += pPts; bot += bPts
        endHand({ kind: r.kind, title: title, lines: lines, p: pPts, b: bPts, good: pPts > 0 })
    }
    function endHand(o) {
        res = o
        if (you >= 100 || bot >= 100) {
            var lines = o.lines.slice()
            var yb = hwYou * 20, bb = hwBot * 20
            var youWon = you > bot ? true : (you === bot ? you + yb >= bot + bb : false)
            // game bonus 100 to the winner (higher score), plus 20 per hand won
            var yt = you + yb + (you >= bot ? 100 : 0), bt = bot + bb + (bot > you ? 100 : 0)
            youWon = yt >= bt
            lines.push(root.t("Game over · bonus 20 per hand won, 100 for the game. Final: you %1 · bot %2", yt, bt))
            res = { kind: o.kind, title: (youWon ? root.t("You win the game!") : root.t("Bot wins the game.")) + " " + o.title, lines: lines, p: o.p, b: o.b, good: youWon }
            if (youWon) wins++; else losses++
            phase = "over"; save(); return
        }
        phase = "result"; save()
    }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("ginrummy") || "null")
            if (o) { wins = o.wins || 0; losses = o.losses || 0; you = o.you || 0; bot = o.bot || 0; hwYou = o.hwYou || 0; hwBot = o.hwBot || 0; handNo = (o.handNo || 1) - 1; dealer = o.dealer || "b"
                     if (you >= 100 || bot >= 100) { you = 0; bot = 0; hwYou = 0; hwBot = 0; handNo = 0 } } } catch (e) {}
        newHand()
    }
    AppHeader { id: hd; title: root.t("Gin Rummy"); note: root.t("YOU %1 · BOT %2", gr.you, gr.bot) + (gr.phase === "over" && gr.hints > 0 ? " · " + (gr.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", gr.hints)) : "") }

    // bot hand
    Caps { x: 24; y: 134; font.pixelSize: root.fs(18); color: "#777"
           text: root.t("BOT · %1 CARDS", gr.bh.length) + (gr.phase === "result" || gr.phase === "over" ? " · " + root.t("REVEALED") : "") }
    Repeater { model: gr.bh.length
        Item { readonly property bool shown: gr.phase === "result" || gr.phase === "over"
               readonly property int grp: shown && gr.barr.group[index] !== undefined ? gr.barr.group[index] : -1
               x: 24 + index * 76; y: 168; width: 70; height: 100
               Rectangle { x: -3; y: -3; width: 74; height: 106; radius: 8; color: parent.grp >= 0 ? gr.tints[parent.grp % 4] : "transparent" }
               Card { readonly property var c: parent.shown ? gr.barr.cards[index] : null
                      up: parent.shown; rank: c ? c.r : 1; suit: c ? c.s : 0; s: 0.6 } } }

    // piles and messages
    Item { id: pile; x: 0; y: 290; width: 858; height: 240
        visible: gr.phase !== "result" && gr.phase !== "over"
        Item { x: 30; y: 0; width: 132; height: 185
            Card { visible: gr.stock.length > 0; up: false; s: 1.1 }
            Rectangle { visible: gr.stock.length === 0; anchors.fill: parent; radius: 12; color: "transparent"; border.color: "#bbb"; border.width: 3 }
            Rectangle { visible: gr.hintTarget === "stock"; anchors.fill: parent; anchors.margins: -8; radius: 18; color: "transparent"; border.width: 6; border.color: "black" }
            Caps { anchors.top: parent.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: root.t("STOCK %1", gr.stock.length); font.pixelSize: root.fs(18); color: "#777" } }
        Item { x: 190; y: 0; width: 132; height: 185
            Rectangle { anchors.fill: parent; radius: 12; color: "transparent"; border.color: "#ccc"; border.width: 3 }
            Card { visible: gr.upc !== null; rank: gr.upc ? gr.upc.r : 1; suit: gr.upc ? gr.upc.s : 0; s: 1.1 }
            Rectangle { visible: gr.hintTarget === "up"; anchors.fill: parent; anchors.margins: -8; radius: 18; color: "transparent"; border.width: 6; border.color: "black" }
            Caps { anchors.top: parent.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: root.t("DISCARD"); font.pixelSize: root.fs(18); color: "#777" } }
        Serif { x: 350; y: 0; width: 480; height: 190; wrapMode: Text.WordWrap; font.pixelSize: root.fs(29); color: gr.hintText !== "" ? root.accent : "#333"; elide: Text.ElideRight
                text: gr.hintText !== "" ? gr.hintText : gr.log !== "" ? gr.log : (gr.phase === "offer" ? root.t("Opening: take the upcard or pass.") : "") }
        Serif { x: 24; y: 246; width: 810; font.pixelSize: root.fs(30); horizontalAlignment: Text.AlignHCenter
                text: gr.phase === "offer" ? root.t("Hand %1 · your move: take the %2 or pass", gr.handNo, gr.upc ? gr.nm(gr.upc) : "")
                    : gr.phase === "draw" ? (gr.stockOnly ? root.t("Draw from the stock") : root.t("Draw from stock or discard pile"))
                    : gr.sel < 0 ? root.t("Tap a card to discard. Deadwood after best discard: %1", gr.curDw)
                    : gr.sel === gr.takenId ? root.t("You can't discard the card you just took")
                    : gr.selDw === 0 ? root.t("Discarding that is GIN (0 deadwood)") : (gr.selDw <= 10 ? root.t("Discarding that leaves %1 deadwood · you may knock", gr.selDw) : root.t("Discarding that leaves %1 deadwood", gr.selDw)) }
    }
    // result panel
    Rectangle { x: 24; y: 290; width: 810; height: Math.max(280, rcol.height + 32); radius: 14; visible: !pile.visible
        border.width: 3; border.color: gr.res && gr.res.kind === "undercut" ? root.accent : "black"
        color: gr.res && gr.res.kind === "gin" ? "#d6eedc" : (gr.res && gr.res.kind === "undercut" ? "#f7d0d2" : "white")
        Column { id: rcol; x: 24; y: 16; width: 762; spacing: 6
            Serif { width: parent.width; text: gr.res ? gr.res.title : ""; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; wrapMode: Text.WordWrap
                    color: gr.res && gr.res.kind === "undercut" ? root.accent : (gr.res && gr.res.good ? root.green : "black") }
            Repeater { model: gr.res ? gr.res.lines : []
                Serif { width: 762; text: modelData; font.pixelSize: root.fs(27); wrapMode: Text.WordWrap; color: "#222" } } } }

    // your hand
    Caps { visible: gr.phase !== "over"; x: 24; y: 588; font.pixelSize: root.fs(18); font.letterSpacing: 2; color: "#777"; text: root.t("YOUR HAND · TINTS MARK MELDS · UNTINTED = DEADWOOD (%1)", gr.arr.dw) }
    Repeater { model: gr.phase === "over" ? 0 : gr.ph.length
        Item { readonly property int grp: gr.arr.group[index] !== undefined ? gr.arr.group[index] : -1
               readonly property var c: gr.arr.cards[index]
               x: 24 + (index % 6) * 138; y: 624 + Math.floor(index / 6) * 196; width: 120; height: 168
               Rectangle { x: -6; y: -6; width: 132; height: 180; radius: 14; color: parent.grp >= 0 ? gr.tints[parent.grp % 4] : "transparent" }
               Card { rank: parent.c ? parent.c.r : 1; suit: parent.c ? parent.c.s : 0; picked: parent.c !== undefined && gr.sel === parent.c.id
                      Rectangle { visible: parent.parent.c !== undefined && gr.hintCardId === parent.parent.c.id; anchors.fill: parent; anchors.margins: -8; radius: 16; color: "transparent"; border.width: 6; border.color: "black" } }
               Caps { visible: parent.c !== undefined && parent.c.id === gr.takenId; anchors.top: parent.bottom; anchors.topMargin: 2; anchors.horizontalCenter: parent.horizontalCenter; text: root.t("NEW"); font.pixelSize: root.fs(18); color: root.blue }
               MouseArea { anchors.fill: parent; enabled: gr.phase === "discard" && parent.c !== undefined
                           onClicked: { gr.sel = gr.sel === parent.c.id ? -1 : parent.c.id; gr.clearHint() } } } }

    // actions
    Row { x: 24; y: 1030; spacing: 12; visible: gr.phase === "offer" || gr.phase === "draw" || gr.phase === "discard"
        Btn { width: 399; label: gr.phase === "offer" ? root.t("Take upcard") : (gr.phase === "draw" ? root.t("Draw stock") : root.t("Discard"))
              filled: true; dim: gr.phase === "discard" && (gr.sel < 0 || gr.sel === gr.takenId)
              Rectangle { visible: gr.hintBtn === 1; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent }
              onClicked: { if (gr.phase === "offer") gr.takeUp(); else if (gr.phase === "draw") gr.drawStock(); else gr.discardSel() } }
        Btn { width: 399
              label: gr.phase === "offer" ? root.t("Pass") : (gr.phase === "draw" ? root.t("Take discard") : (gr.selDw === 0 ? root.t("GIN!") : root.t("Knock")))
              dim: (gr.phase === "draw" && (gr.stockOnly || gr.upc === null)) || (gr.phase === "discard" && (gr.selDw < 0 || gr.selDw > 10 || gr.sel === gr.takenId))
              Rectangle { visible: gr.hintBtn === 2; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent }
              onClicked: { if (gr.phase === "offer") gr.pass(); else if (gr.phase === "draw") { if (!gr.stockOnly && gr.upc) gr.takeUp() } else gr.knock() } }
    }
    Btn { x: 24; y: 1030; width: 810; visible: gr.phase === "result"; label: root.t("Next hand"); filled: true; onClicked: gr.newHand() }
    Btn { x: 24; y: 1030; width: 810; visible: gr.phase === "over"; label: root.t("New game"); filled: true; onClicked: gr.newGame() }
    Row { x: 24; y: 1150; spacing: 12
        Btn { width: 200; label: root.t("Restart"); size: 28; onClicked: gr.newGame() }
        Btn { width: 200; label: root.t("Hint"); size: 28; visible: gr.hintsOn; dim: gr.phase !== "offer" && gr.phase !== "draw" && gr.phase !== "discard"; onClicked: gr.showHint() }
        Serif { width: gr.hintsOn ? 382 : 594; height: 96; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(28); color: "#555"
                text: root.t("Hand %1 · hands won %2–%3", gr.handNo, gr.hwYou, gr.hwBot) + "\n" + root.t("Games: %1 won, %2 lost", gr.wins, gr.losses) } }
}

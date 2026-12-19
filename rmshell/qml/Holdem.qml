import QtQuick
import "Cards.js" as C
import "HintsCards.js" as HC
Item {
    id: pk
    readonly property var names: ["You", "Ada", "Bram", "Cees"]
    // t: "You"
    // what a player did last (lastAct, also read by the code: shown through root.t)
    // t: "SB %1"
    // t: "BB %1"
    // t: "Fold"
    // t: "Check"
    // t: "Call %1"
    // t: "Raise %1"
    // t: "All-in %1"
    // hand names (Cards.js NAMES, a shared library)
    // t: "High card"
    // t: "Pair"
    // t: "Two pair"
    // t: "Three of a kind"
    // t: "Straight"
    // t: "Flush"
    // t: "Full house"
    // t: "Four of a kind"
    // t: "Straight flush"
    // t: "Royal flush"
    // hint reasons (HintsCards.holdem, a shared library)
    // t: "About %1% to win: raise."
    // t: "%1. About %2% to win: raise."
    // t: "About %1% to win: check, it costs nothing to see more."
    // t: "%1. About %2% to win: check, it costs nothing to see more."
    // t: "About %1% to win and the call needs %2% (%3 to win %4): call."
    // t: "%1. About %2% to win and the call needs %3% (%4 to win %5): call."
    // t: "About %1% to win, but the call needs %2% (%3 to win %4): fold."
    // t: "%1. About %2% to win, but the call needs %3% (%4 to win %5): fold."
    readonly property int sb: 10
    readonly property int bb: 20
    property var stack: [1000, 1000, 1000, 1000]
    property var hole: [[], [], [], []]
    property var board: []
    property var deck: []
    property var bet: [0, 0, 0, 0]
    property var contrib: [0, 0, 0, 0]
    property var folded: [false, false, false, false]
    property var acted: [false, false, false, false]
    property var lastAct: ["", "", "", ""]
    property int button: 0
    property int toAct: -1
    property int curBet: 0
    property int minRaise: 20
    property int raises: 0
    property int street: 0             // 0 preflop … 3 river, 4 hand over
    property bool showdown: false
    property string msg: root.t("Tap Deal to start")
    property var winners: []
    readonly property int pot: contrib.reduce(function(a, b) { return a + b }, 0)
    readonly property bool myTurn: toAct === 0 && street < 4
    readonly property int toCall: Math.max(0, curBet - bet[0])
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property string hintAct: ""                // "fold" | "call" | "raise": the button the hint points at
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintAct = ""; hintText = ""; hintT.stop() }
    function showHint() {
        if (hintText !== "") { hintT.restart(); return }
        if (!myTurn) { hintText = root.t("No hint: wait for your turn."); hintT.restart(); return }
        var opp = [1, 2, 3].filter(function(j) { return inHand(j) }).length
        var r = HC.holdem(C, { hole: hole[0], board: board, opp: opp, toCall: Math.min(toCall, stack[0]), pot: pot, canRaise: stack[0] > toCall, sims: 300 })
        hintAct = r.act === "check" ? "call" : r.act; hintText = r.reason; hints++; hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: pk.clearHint() }
    Timer {                                    // screenshot hook "app:Holdem#hint": deal, then ask for a hint on our turn
        interval: 600; repeat: true; running: root.page.indexOf("#hint") > 0 && pk.hints === 0
        onTriggered: { if (pk.hole[0].length === 0) pk.deal(); else if (pk.myTurn) pk.showHint() }
    }

    function inHand(i) { return !folded[i] && (stack[i] > 0 || contrib[i] > 0) && hole[i].length === 2 }
    function canAct(i) { return inHand(i) && stack[i] > 0 }
    function nextFrom(i, pred) { for (var k = 1; k <= 4; k++) { var j = (i + k) % 4; if (pred(j)) return j } return -1 }
    function set(prop, i, v) { var a = pk[prop].slice(); a[i] = v; pk[prop] = a }
    function put(i, amount) {                  // move chips from stack to the table
        amount = Math.min(amount, stack[i]); set("stack", i, stack[i] - amount); set("bet", i, bet[i] + amount); set("contrib", i, contrib[i] + amount)
    }
    function deal() {
        var alive = [0, 1, 2, 3].filter(function(i) { return stack[i] > 0 })
        if (stack[0] <= 0 || alive.length < 2) return
        clearHint()
        var d = C.deck(1), h = [[], [], [], []]
        for (var i = 0; i < 4; i++) if (stack[i] > 0) h[i] = [d.pop(), d.pop()]
        hole = h; deck = d; board = []; bet = [0, 0, 0, 0]; contrib = [0, 0, 0, 0]
        folded = [0, 1, 2, 3].map(function(i) { return stack[i] <= 0 }); lastAct = ["", "", "", ""]; winners = []; showdown = false
        button = nextFrom(button, function(j) { return stack[j] > 0 })
        var heads = alive.length === 2
        var s = heads ? button : nextFrom(button, function(j) { return stack[j] > 0 })
        var b = nextFrom(s, function(j) { return stack[j] > 0 })
        put(s, sb); put(b, bb); set("lastAct", s, "SB " + sb); set("lastAct", b, "BB " + bb)
        curBet = bb; minRaise = bb; raises = 0; street = 0; acted = [false, false, false, false]; msg = ""
        toAct = nextFrom(b, canAct)
        advance()
    }
    function act(i, kind, raiseTo) {
        if (i === 0) clearHint()
        if (kind === "fold") { set("folded", i, true); set("lastAct", i, "Fold") }
        else if (kind === "call") { var c = Math.min(curBet - bet[i], stack[i]); put(i, c); set("lastAct", i, c === 0 ? "Check" : stack[i] === 0 ? "All-in " + bet[i] : "Call " + c) }
        else {                                  // raise to raiseTo (capped at all-in)
            var target = Math.min(raiseTo, bet[i] + stack[i])
            var inc = target - curBet
            put(i, target - bet[i])
            if (target > curBet) { if (inc >= minRaise) minRaise = inc; curBet = target; acted = [false, false, false, false]; raises++ }
            set("lastAct", i, stack[i] === 0 ? "All-in " + bet[i] : "Raise " + target)
        }
        set("acted", i, true)
        toAct = nextFrom(i, canAct)
        advance()
    }
    function streetDone() {
        for (var i = 0; i < 4; i++) if (canAct(i) && (!acted[i] || bet[i] < curBet)) return false
        return true
    }
    function advance() {
        var live = [0, 1, 2, 3].filter(inHand)
        if (live.length === 1) { award([[live[0]], pot]); return }
        var actors = [0, 1, 2, 3].filter(canAct)
        if (streetDone() || (actors.length <= 1 && (actors.length === 0 || bet[actors[0]] >= curBet))) {
            if (street === 3 || actors.length <= 1) { while (board.length < 5) dealStreet(); finishShowdown(); return }
            dealStreet()
            toAct = nextFrom(button, canAct)
        }
        if (toAct > 0) botTimer.restart()
    }
    function dealStreet() {
        var d = deck.slice(), b = board.slice()
        d.pop()                                  // burn
        var n = b.length === 0 ? 3 : 1
        for (var k = 0; k < n; k++) b.push(d.pop())
        deck = d; board = b; street = b.length === 3 ? 1 : b.length === 4 ? 2 : 3
        bet = [0, 0, 0, 0]; curBet = 0; minRaise = bb; raises = 0; acted = [false, false, false, false]
        var la = lastAct.slice(); for (var i = 0; i < 4; i++) if (!folded[i] && la[i].indexOf("All-in") < 0) la[i] = ""; lastAct = la
    }
    function finishShowdown() {
        showdown = true
        var score = [0, 1, 2, 3].map(function(i) { return inHand(i) ? C.best(hole[i].concat(board)) : -1 })
        var levels = [0, 1, 2, 3].filter(inHand).map(function(i) { return contrib[i] }).sort(function(a, b) { return a - b })
        var prev = 0, st = stack.slice(), won = [0, 0, 0, 0]
        levels.forEach(function(lvl) {
            if (lvl <= prev) return
            var part = 0; for (var i = 0; i < 4; i++) part += Math.min(contrib[i], lvl) - Math.min(contrib[i], prev)
            var elig = [0, 1, 2, 3].filter(function(i) { return inHand(i) && contrib[i] >= lvl })
            var top = Math.max.apply(null, elig.map(function(i) { return score[i] }))
            var w = elig.filter(function(i) { return score[i] === top })
            for (var k = 0; k < w.length; k++) won[w[k]] += Math.floor(part / w.length) + (k === 0 ? part % w.length : 0)
            prev = lvl
        })
        for (var j = 0; j < 4; j++) st[j] += won[j]
        stack = st
        winners = [0, 1, 2, 3].filter(function(i) { return won[i] > 0 })
        var w0 = winners[0]
        var hand = root.t(C.NAMES[C.category(score[w0])])
        msg = winners.length > 1 ? root.t("%1 split %2 · %3", winners.map(function(i) { return i === 0 ? root.t("You") : names[i] }).join(" & "), won[w0], hand)
                                 : w0 === 0 ? root.t("You win %1 · %2", won[w0], hand) : root.t("%1 wins %2 · %3", names[w0], won[w0], hand)
        endHand()
    }
    function award(arr) {
        var st = stack.slice(); st[arr[0][0]] += arr[1]; stack = st; winners = arr[0]
        msg = arr[0][0] === 0 ? root.t("You win %1", arr[1]) : root.t("%1 wins %2", names[arr[0][0]], arr[1])
        endHand()
    }
    function endHand() {
        street = 4; toAct = -1
        if (stack[0] <= 0) msg = root.t("%1 · you're out", msg)
        else if ([1, 2, 3].every(function(i) { return stack[i] <= 0 })) msg = root.t("You cleaned out the table!")
    }
    function botMove(i) {
        var opp = [0, 1, 2, 3].filter(function(j) { return j !== i && inHand(j) }).length
        var e = C.equity(hole[i], board, Math.max(1, opp), 90)
        var need = curBet - bet[i], potNow = pot
        var odds = need / Math.max(1, potNow + need)
        var r = Math.random()
        var strong = e > (opp >= 2 ? 0.45 : 0.62)
        if ((strong && r < 0.75 && (raises < 2 || e > 0.8)) || (need === 0 && r < 0.07 && raises === 0)) {
            var size = curBet + Math.max(minRaise, Math.round((potNow + need) * (e > 0.75 ? 1 : 0.6) / 10) * 10)
            if (e > 0.85 && r < 0.3) size = bet[i] + stack[i]
            act(i, "raise", size)
        } else if (need === 0 || e > odds + 0.04 || (need <= bb && e > 0.2)) act(i, "call")
        else act(i, "fold")
    }
    readonly property bool auto: root.page.indexOf("#auto") > 0          // self-play test mode
    Timer { id: botTimer; interval: pk.auto ? 10 : 750; onTriggered: if (pk.toAct > 0 && pk.street < 4) pk.botMove(pk.toAct) }
    Timer {
        interval: 30; repeat: true; running: pk.auto
        onTriggered: {
            if (pk.myTurn) pk.botMove(0)
            else if (pk.street === 4 || pk.hole[0].length === 0) {
                if (pk.stack[0] <= 0 || [1, 2, 3].every(function(i) { return pk.stack[i] <= 0 })) pk.stack = [1000, 1000, 1000, 1000]
                pk.deal()
            }
        }
    }

    AppHeader { id: hd; title: root.t("Texas Hold'em"); note: root.t("BLINDS %1/%2", pk.sb, pk.bb) }
    Row {
        id: bots; anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 15
        Repeater {
            model: [1, 2, 3]
            Rectangle {
                readonly property int i: modelData
                width: 276; height: 330; radius: 18; border.width: pk.toAct === i ? 7 : 3
                border.color: pk.winners.indexOf(i) >= 0 ? "#178a3c" : pk.toAct === i ? root.accent : "black"
                color: pk.folded[i] ? "#eee" : "white"
                Column { x: 16; y: 12; spacing: 2
                    Row { spacing: 10
                        Serif { text: root.t(pk.names[parent.parent.parent.i]); font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                        Caps { anchors.verticalCenter: parent.verticalCenter; visible: pk.button === parent.parent.parent.i; text: root.t("D"); color: root.accent } }
                    Caps { text: pk.stack[parent.parent.i] > 0 || pk.contrib[parent.parent.i] > 0 ? root.t("%1 CHIPS", pk.stack[parent.parent.i]) : root.t("OUT"); color: "#666"; font.pixelSize: root.fs(18) } }
                Row { x: 16; y: 100; spacing: -50
                    Repeater { model: pk.hole[parent.parent.i]
                        Card { rank: modelData.r; suit: modelData.s; s: 0.95; up: pk.showdown && !pk.folded[parent.parent.i] } } }
                Caps { x: 16; anchors.bottom: parent.bottom; anchors.bottomMargin: 14; text: root.t(pk.lastAct[parent.i]).toUpperCase(); font.pixelSize: root.fs(18)
                       color: pk.lastAct[parent.i].indexOf("Raise") === 0 || pk.lastAct[parent.i].indexOf("All") === 0 ? root.accent : "black" }
            }
        }
    }
    Item {
        id: mid; anchors.top: bots.bottom; anchors.topMargin: 20; width: 858; height: 330
        Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("POT %1", pk.pot); font.pixelSize: root.fs(24) }
        Row { anchors.horizontalCenter: parent.horizontalCenter; y: 44; spacing: 12
            Repeater { model: 5
                Item { width: 150; height: 210
                    Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border.color: "#ccc"; border.width: 2; visible: index >= pk.board.length }
                    Card { visible: index < pk.board.length; rank: visible ? pk.board[index].r : 1; suit: visible ? pk.board[index].s : 0; s: 1.25 } } } }
        Serif { x: 0; y: 256; width: 858; height: 74; visible: pk.hintText !== ""; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
                text: root.t(pk.hintText); font.pixelSize: root.fs(28); color: root.accent }
        Serif { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; text: pk.msg; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
                color: pk.winners.indexOf(0) >= 0 ? "#178a3c" : "black" }
    }
    Item {
        id: me; anchors.top: mid.bottom; anchors.topMargin: 16; width: 858; height: 310
        Row { spacing: 16
            Repeater { model: pk.hole[0]; Card { rank: modelData.r; suit: modelData.s; s: 1.7; picked: pk.myTurn } } }
        Column { anchors.right: parent.right; y: 20; spacing: 8
            Serif { anchors.right: parent.right; text: pk.stack[0]; font.pixelSize: root.fs(80); font.weight: Font.DemiBold }
            Caps { anchors.right: parent.right; text: pk.button === 0 ? root.t("YOUR CHIPS · DEALER") : root.t("YOUR CHIPS"); color: "#777" }
            Caps { anchors.right: parent.right; text: root.t(pk.lastAct[0]).toUpperCase(); color: root.accent }
            Caps { anchors.right: parent.right; visible: pk.hole[0].length === 2 && pk.board.length >= 3 && !pk.folded[0]
                   text: visible ? root.t(C.NAMES[C.category(C.best(pk.hole[0].concat(pk.board)))]).toUpperCase() : ""; color: "#178a3c" }
            Btn { anchors.right: parent.right; width: 240; height: 80; size: 30; label: root.t("Hint"); visible: pk.hintsOn && pk.myTurn; onClicked: pk.showHint() } }
    }
    Grid {
        anchors.bottom: parent.bottom; columns: 2; spacing: 14; visible: pk.myTurn
        Btn { width: 422; height: 90; label: root.t("Fold##poker"); onClicked: pk.act(0, "fold")
              Rectangle { visible: pk.hintAct === "fold"; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { width: 422; height: 90; filled: true; label: pk.toCall === 0 ? root.t("Check##poker") : root.t("Call %1##poker", Math.min(pk.toCall, pk.stack[0])); onClicked: pk.act(0, "call")
              Rectangle { visible: pk.hintAct === "call"; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { width: 422; height: 90; size: 28; label: root.t("Raise to %1", Math.min(pk.curBet + Math.max(pk.minRaise, Math.round(pk.pot / 20) * 10), pk.bet[0] + pk.stack[0]))
              dim: pk.stack[0] <= pk.toCall; onClicked: if (pk.stack[0] > pk.toCall) pk.act(0, "raise", pk.curBet + Math.max(pk.minRaise, Math.round(pk.pot / 20) * 10))
              Rectangle { visible: pk.hintAct === "raise"; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { width: 422; height: 90; size: 28; label: root.t("All-in %1", pk.bet[0] + pk.stack[0]); onClicked: pk.act(0, "raise", pk.bet[0] + pk.stack[0]) }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 14; visible: !pk.myTurn && (pk.street === 4 || pk.hole[0].length === 0)
        Btn { width: 560; height: 120; filled: true; size: 36; label: root.t("Deal"); visible: pk.stack[0] > 0 && [1, 2, 3].some(function(i) { return pk.stack[i] > 0 }); onClicked: pk.deal() }
        Btn { width: 284; height: 120; size: 32; label: root.t("New table")
              onClicked: { pk.stack = [1000, 1000, 1000, 1000]; pk.hole = [[], [], [], []]; pk.board = []; pk.contrib = [0, 0, 0, 0]; pk.bet = [0, 0, 0, 0]; pk.street = 4; pk.msg = root.t("Fresh table · 1000 chips each"); pk.winners = []; pk.lastAct = ["", "", "", ""]; pk.hints = 0 } }
    }
    Caps { anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; visible: !pk.myTurn && pk.street < 4 && pk.hole[0].length > 0
           text: pk.toAct > 0 ? root.t("%1 IS THINKING…", pk.names[pk.toAct].toUpperCase()) : ""; color: "#777"; font.pixelSize: root.fs(22) }
}

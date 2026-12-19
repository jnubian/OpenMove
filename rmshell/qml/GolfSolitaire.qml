import QtQuick
import "Cards.js" as C
import "GolfSolitaire.js" as G
import "CardHints.js" as HI
Item {
    id: gf
    property var cols: []                      // 7 columns of cards, last = available
    property var stock: []
    property var waste: []
    property var holes: []                     // scores of finished holes in this round
    property bool done: false
    property bool recorded: false
    property int best: 0                       // lowest 9-hole round (0 = none yet)
    property int rounds: 0
    property int bestHole: -1
    property var hm: null                    // hinted step (see CardHints.js), marked on the board
    property string hmText: ""
    property int hints: 0
    readonly property string hintNote: hints > 0 ? " \u00b7 " + (hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", hints)) : ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    Timer { id: hmT; interval: 8000; onTriggered: gf.clearHm() }
    function clearHm() { hm = null; hmText = "" }
    onColsChanged: clearHm()
    onStockChanged: clearHm()
    onWasteChanged: clearHm()
    function showHint() {
        if (done) return
        var h = HI.golf(cols, stock, waste), ok = h.col !== undefined || h.draw === true
        if (ok && !hmText) hints++
        // hint lines from CardHints.golf():
        // t: "Play the %1 on the %2: it starts a run of %3"  // t: "Play the %1 on the %2"  // t: "Draw from the stock: no column card fits"
        // t: "No hint: no column card fits the waste"
        hm = ok ? h : null; hmText = root.t(h.text); hmT.restart()
    }
    property var hist: []
    readonly property int rem: cols.reduce(function(a, c) { return a + c.length }, 0)
    readonly property var wtop: waste.length ? waste[waste.length - 1] : null
    readonly property int holeNo: recorded ? holes.length : holes.length + 1
    readonly property int total: holes.reduce(function(a, b) { return a + b }, 0)
    readonly property bool roundOver: recorded && holes.length >= 9
    function adj(a, b) { return Math.abs(a - b) === 1 }
    function playable(i) { var c = cols[i]; return !done && wtop !== null && c && c.length > 0 && adj(c[c.length - 1].r, wtop.r) }
    readonly property bool stuck: G.status(cols, stock, waste) === "stuck"
    function snap() { var h = hist.slice(); h.push(JSON.stringify({ c: cols, s: stock, w: waste })); if (h.length > 80) h.shift(); hist = h }
    function undo() { if (done || !hist.length) return; var h = hist.slice(), o = JSON.parse(h.pop()); hist = h; cols = o.c; stock = o.s; waste = o.w }
    function save() { sys.writeData("golfsol", JSON.stringify({ best: best, rounds: rounds, bestHole: bestHole, holes: holes })) }
    function deal() {
        hints = 0
        if (roundOver) holes = []
        var d = C.deck(1), cs = []
        for (var i = 0; i < 7; i++) cs.push(d.splice(0, 5))
        cols = cs; waste = [d.pop()]; stock = d; done = false; recorded = false; hist = []
        save()
    }
    function newRound() { holes = []; deal() }
    function play(i) {
        if (!playable(i)) return
        snap()
        var cs = cols.slice(), c = cs[i].slice(), card = c.pop(); cs[i] = c; cols = cs
        waste = waste.concat([card])
        check()
    }
    function draw() {
        if (done || !stock.length) return
        snap()
        var s = stock.slice(), c = s.pop(); stock = s; waste = waste.concat([c])
        check()
    }
    function check() {
        if (rem === 0 || stuck) {
            done = true; recorded = true
            holes = holes.concat([rem])
            if (bestHole < 0 || rem < bestHole) bestHole = rem
            if (holes.length >= 9) { rounds++; if (best === 0 || total < best) best = total }
            save()
        }
    }
    Component.onCompleted: {
        Qt.callLater(function() { if (startPage.indexOf("#hint") >= 0) showHint() })
        try { var o = JSON.parse(sys.readData("golfsol") || "null")
            if (o) { best = o.best || 0; rounds = o.rounds || 0; bestHole = o.bestHole === undefined ? -1 : o.bestHole; holes = (o.holes || []).slice(0, 9)
                     if (holes.length >= 9) holes = [] } } catch (e) {}
        deal()
    }
    AppHeader { id: hd; title: root.t("Golf Solitaire"); note: (gf.stuck ? root.t("NO MOVES LEFT") : root.t("HOLE %1/9 · %2", Math.min(gf.holeNo, 9), gf.rem)) + (gf.done ? gf.hintNote : "") }
    Caps { id: cap; anchors.top: hd.bottom; anchors.topMargin: 16; x: 24; width: 810; wrapMode: Text.WordWrap; font.pixelSize: root.fs(20); color: "#777"; text: root.t("BOTTOM CARDS · ONE UP OR DOWN FROM THE WASTE") }
    Item { id: board; anchors.top: cap.bottom; anchors.topMargin: 26; width: 858; height: 430
        Repeater { model: 7
            Item { id: colItem; readonly property int ci: index
                   x: 6 + index * 122; width: 114; height: 430
                   Repeater { model: gf.cols[colItem.ci] ? gf.cols[colItem.ci].length : 0
                       Item { readonly property var cd: gf.cols[colItem.ci] ? gf.cols[colItem.ci][index] : undefined
                              readonly property bool isTop: gf.cols[colItem.ci] ? index === gf.cols[colItem.ci].length - 1 : false
                              x: 0; y: index * 64; width: 114; height: 160
                              Rectangle { visible: parent.isTop && gf.playable(colItem.ci); x: -5; y: -5; width: 124; height: 170; radius: 12; color: "transparent"; border.width: 4; border.color: root.green }
                              Card { s: 0.95; rank: parent.cd ? parent.cd.r : 1; suit: parent.cd ? parent.cd.s : 0 }
                              Rectangle { visible: parent.isTop && gf.hm !== null && gf.hm.col === colItem.ci; x: -7; y: -7; width: 128; height: 174; radius: 14; color: "transparent"; border.width: 6; border.color: root.accent }
                              MouseArea { anchors.fill: parent; enabled: parent.isTop; onClicked: gf.play(colItem.ci) } } } } }
    }
    Row { id: piles; anchors.top: board.bottom; anchors.topMargin: 36; anchors.horizontalCenter: parent.horizontalCenter; spacing: 60
        Item { width: 160; height: 224
            Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border.color: "#bbb"; border.width: 3
                Text { anchors.centerIn: parent; text: "×"; font.family: "Noto Sans"; font.pixelSize: 70; color: "#bbb" } }
            Card { visible: gf.stock.length > 0; up: false; s: 1.33 }
            Rectangle { visible: gf.hm !== null && gf.hm.draw === true; anchors.fill: parent; anchors.margins: -6; radius: 18; color: "transparent"; border.width: 5; border.color: root.accent }
            Caps { anchors.top: parent.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; text: root.t("STOCK %1", gf.stock.length); color: "#777"; font.pixelSize: root.fs(18) }
            MouseArea { anchors.fill: parent; onClicked: gf.draw() } }
        Item { width: 160; height: 224
            Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border.color: "#ddd"; border.width: 3 }
            Card { visible: gf.wtop !== null; rank: gf.wtop ? gf.wtop.r : 1; suit: gf.wtop ? gf.wtop.s : 0; s: 1.33 }
            Caps { anchors.top: parent.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; text: root.t("WASTE"); color: "#777"; font.pixelSize: root.fs(18) } }
    }
    Serif { id: info; anchors.top: piles.bottom; anchors.topMargin: 56; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(32); wrapMode: Text.WordWrap
            color: gf.done ? (gf.rem === 0 ? root.green : root.accent) : "#333"
            text: gf.roundOver ? (gf.best === gf.total ? root.t("Round over: %1 strokes · new best!", gf.total) : root.t("Round over: %1 strokes", gf.total))
                : gf.done ? (gf.rem === 0 ? root.t("Hole cleared! Score 0") : root.t("No moves left · score %1", gf.rem)) : root.t("Strokes this hole = cards left") }
    Serif { anchors.top: info.bottom; anchors.topMargin: 10; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(27); color: "#666"; wrapMode: Text.WordWrap
            text: root.t("Holes: %1  (total %2)\nBest round %3 · best hole %4 · rounds %5", gf.holes.length ? gf.holes.join(" · ") : "–", gf.total, gf.best ? gf.best : "–", gf.bestHole >= 0 ? gf.bestHole : "–", gf.rounds) }
    Caps { anchors.bottom: btnRow.top; anchors.bottomMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter; visible: (gf.stuck && !gf.roundOver) || gf.hmText !== ""; text: gf.hmText !== "" ? gf.hmText.toUpperCase() : root.t("NO MOVES LEFT. ON TO THE NEXT HOLE."); color: root.accent; font.pixelSize: root.fs(18) }
    Row { id: btnRow; anchors.bottom: parent.bottom; spacing: 12
        Btn { width: gf.hintOn ? 205 : 274; label: root.t("Undo"); dim: gf.done || gf.hist.length === 0; onClicked: gf.undo() }
        Btn { visible: gf.hintOn; width: 205; label: root.t("Hint"); dim: gf.done; size: 30; onClicked: gf.showHint() }
        Btn { width: gf.hintOn ? 205 : 274; label: root.t("New round"); size: 30; onClicked: gf.newRound() }
        Btn { width: gf.hintOn ? 205 : 274; label: gf.roundOver ? root.t("New round") : root.t("Next hole"); filled: gf.done; dim: !gf.done; size: 30
              onClicked: { if (gf.roundOver) gf.newRound(); else if (gf.done) gf.deal() } }
    }
}

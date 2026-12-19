import QtQuick
import "Cards.js" as C
import "TriPeaks.js" as TP
import "CardHints.js" as HI
Item {
    id: tp
    readonly property var geo: TP.layout()
    property var tab: []                       // 28 cards or null
    property var stock: []
    property var waste: []
    property int streak: 0
    property int score: 0
    property int peaks: 0
    property bool done: false
    property string msg: ""
    property var hist: []
    property int best: 0
    property int games: 0
    property int clears: 0
    property var hm: null                    // hinted step (see CardHints.js), marked on the board
    property string hmText: ""
    property int hints: 0
    readonly property string hintNote: hints > 0 ? " \u00b7 " + (hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", hints)) : ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    Timer { id: hmT; interval: 8000; onTriggered: tp.clearHm() }
    function clearHm() { hm = null; hmText = "" }
    onTabChanged: clearHm()
    onStockChanged: clearHm()
    onWasteChanged: clearHm()
    function showHint() {
        if (done) return
        var h = HI.tripeaks(tab, geo, stock, waste), ok = h.idx !== undefined || h.draw === true
        if (ok && !hmText) hints++
        hm = ok ? h : null; hmText = root.t(h.text); hmT.restart()
        // t: "Play the %1 on the %2: it keeps a run of %3 going"
        // t: "Play the %1 on the %2: it uncovers 1 card"
        // t: "Play the %1 on the %2: it uncovers %3 cards"
        // t: "Play the %1 on the %2"
        // t: "Draw from the stock: no board card fits"
        // t: "No hint: no board card fits the waste"
    }
    readonly property int rem: tab.filter(function(c) { return c }).length
    readonly property var wtop: waste.length ? waste[waste.length - 1] : null
    function avail(i) {
        if (!tab[i]) return false
        var cv = geo[i].covers
        for (var k = 0; k < cv.length; k++) if (tab[cv[k]]) return false
        return true
    }
    function playable(i) { return !done && wtop !== null && avail(i) && TP.adjacent(tab[i].r, wtop.r) }
    readonly property bool stuck: TP.status(tab, geo, stock, waste) === "stuck"
    function snap() { var h = hist.slice(); h.push(JSON.stringify({ t: tab, s: stock, w: waste, k: streak, sc: score, p: peaks, m: msg })); if (h.length > 80) h.shift(); hist = h }
    function undo() {
        if (done || !hist.length) return
        var h = hist.slice(), o = JSON.parse(h.pop()); hist = h
        tab = o.t; stock = o.s; waste = o.w; streak = o.k; score = o.sc; peaks = o.p; msg = o.m
    }
    function save() { sys.writeData("tripeaks", JSON.stringify({ best: best, games: games, clears: clears })) }
    function deal() {
        hints = 0
        var d = C.deck(1)
        tab = d.splice(0, 28); waste = [d.pop()]; stock = d
        streak = 0; score = 0; peaks = 0; done = false; hist = []; msg = root.t("Tap a card one higher or lower than the waste card.")
    }
    function play(i) {
        if (!playable(i)) return
        snap()
        var t = tab.slice(), c = t[i]; t[i] = null; tab = t
        waste = waste.concat([c]); streak++
        var pts = 5 * streak
        msg = root.t("Streak %1 · +%2", streak, pts)
        if (i < 3) { peaks++; pts += 30 * peaks; msg += " · " + root.t("peak cleared, +%1", 30 * peaks) }
        score += pts
        after()
    }
    function draw() {
        if (done || !stock.length) return
        snap()
        var s = stock.slice(), c = s.pop(); stock = s; waste = waste.concat([c]); streak = 0; msg = root.t("Streak broken.")
        after()
    }
    function after() {
        var cleared = rem === 0
        if (cleared) { var b = 10 * stock.length; score += b; msg = root.t("Board cleared! Stock bonus +%1", b) }
        if (cleared || stuck) {
            done = true; games++
            if (cleared) clears++
            if (score > best) best = score
            if (!cleared) msg = root.t("No moves left · %1 cards remain.", rem)
            save()
        }
    }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("tripeaks") || "null"); if (o) { best = o.best || 0; games = o.games || 0; clears = o.clears || 0 } } catch (e) {}
        deal()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)
    }
    AppHeader { id: hd; title: root.t("TriPeaks"); note: (tp.stuck ? root.t("NO MOVES LEFT") : root.t("%1 PTS · BEST %2", tp.score, tp.best)) + (tp.done ? tp.hintNote : "") }
    Caps { id: cap; anchors.top: hd.bottom; anchors.topMargin: 16; x: 24; font.pixelSize: root.fs(18); color: "#777"; text: root.t("CLEAR THE THREE PEAKS · ±1 · A AND K TOUCH") }
    Item { id: board; x: 0; anchors.top: cap.bottom; anchors.topMargin: 26; width: 858; height: 360
        Repeater { model: 28
            Item { readonly property bool vis: tp.tab[index] !== null && tp.tab[index] !== undefined
                   readonly property bool ok: vis && tp.playable(index)
                   visible: vis
                   x: 6 + tp.geo[index].x * 85.2; y: tp.geo[index].row * 76; width: 83; height: 116
                   Rectangle { visible: parent.ok; x: -4; y: -4; width: 91; height: 124; radius: 10; color: "transparent"; border.width: 4; border.color: root.green }
                   Rectangle { visible: tp.hm !== null && tp.hm.idx === index; x: -6; y: -6; width: 95; height: 128; radius: 10; color: "transparent"; border.width: 6; border.color: root.accent }
                   Card { s: 0.69; up: tp.avail(index); rank: parent.vis ? tp.tab[index].r : 1; suit: parent.vis ? tp.tab[index].s : 0 }
                   MouseArea { anchors.fill: parent; onClicked: tp.play(index) } } }
    }
    Row { id: piles; anchors.top: board.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 60
        Item { width: 160; height: 224
            Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border.color: "#bbb"; border.width: 3
                Text { anchors.centerIn: parent; text: "×"; font.family: "Noto Sans"; font.pixelSize: 70; color: "#bbb" } }
            Card { visible: tp.stock.length > 0; up: false; s: 1.33 }
            Rectangle { visible: tp.hm !== null && tp.hm.draw === true; anchors.fill: parent; anchors.margins: -6; radius: 18; color: "transparent"; border.width: 5; border.color: root.accent }
            Caps { anchors.top: parent.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; text: root.t("STOCK %1", tp.stock.length); color: "#777"; font.pixelSize: root.fs(18) }
            MouseArea { anchors.fill: parent; onClicked: tp.draw() } }
        Item { width: 160; height: 224
            Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border.color: "#ddd"; border.width: 3 }
            Card { visible: tp.wtop !== null; rank: tp.wtop ? tp.wtop.r : 1; suit: tp.wtop ? tp.wtop.s : 0; s: 1.33 }
            Caps { anchors.top: parent.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; text: root.t("WASTE"); color: "#777"; font.pixelSize: root.fs(18) } }
    }
    Serif { id: info; anchors.top: piles.bottom; anchors.topMargin: 56; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(32)
            color: tp.done ? (tp.rem === 0 ? root.green : root.accent) : "#333"; text: tp.msg }
    Serif { anchors.top: info.bottom; anchors.topMargin: 10; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(27); color: "#666"
            text: root.t("Streak %1 · peaks %2/3 · cards left %3", tp.streak, tp.peaks, tp.rem) + "\n" + root.t("Games %1 · boards cleared %2", tp.games, tp.clears) }
    Caps { anchors.bottom: btnRow.top; anchors.bottomMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter; visible: tp.stuck || tp.hmText !== ""; text: tp.hmText !== "" ? tp.hmText.toUpperCase() : root.t("NO MOVES LEFT. DEAL AGAIN."); color: root.accent; font.pixelSize: root.fs(18) }
    Row { id: btnRow; anchors.bottom: parent.bottom; spacing: 12
        Btn { width: tp.hintOn ? 200 : 274; label: root.t("Undo"); dim: tp.done || tp.hist.length === 0; onClicked: tp.undo() }
        Btn { visible: tp.hintOn; width: 200; label: root.t("Hint"); dim: tp.done; onClicked: tp.showHint() }
        NewBtn { width: tp.hintOn ? 430 : 560; caption: tp.done ? root.t("Deal again") : root.t("New game"); filledWhen: tp.done; busy: tp.hist.length > 0 && !tp.done; onConfirmed: tp.deal() }
    }
}

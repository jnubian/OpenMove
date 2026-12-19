import QtQuick
import "Cards.js" as C
import "Pyramid.js" as P
import "CardHints.js" as HI
Item {
    id: py
    property var pyr: []                      // 28 cards or null when removed
    property var stock: []
    property var waste: []
    property var sel: null                    // {src: "p"|"w", i}
    property int passes: 0
    property int score: 0
    property var hm: null                    // hinted step (see CardHints.js), marked on the board
    property string hmText: ""
    property int hints: 0
    readonly property string hintNote: hints > 0 ? " \u00b7 " + (hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", hints)) : ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    Timer { id: hmT; interval: 8000; onTriggered: py.clearHm() }
    function clearHm() { hm = null; hmText = "" }
    onPyrChanged: clearHm()
    onStockChanged: clearHm()
    onWasteChanged: clearHm()
    onSelChanged: clearHm()
    function showHint() {
        var h = HI.pyramid(pyr, stock, waste, passes), ok = !!(h.marks || h.draw)
        if (ok && !hmText) hints++
        // hint lines from CardHints.pyramid():
        // t: "Remove the %1: a King goes alone"  // t: "Pair the %1 with the %2 on the waste: they make 13"  // t: "Pair the %1 with the %2: they make 13"
        // t: "Remove the %1 on the waste: a King goes alone"  // t: "Draw from the stock: nothing pairs up yet"
        // t: "Turn the waste over again for another pass"  // t: "No hint: no pair adds up to 13. Start again."
        hm = ok ? h : null; hmText = root.t(h.text); hmT.restart()
    }
    function marked(src, i) { if (hm === null || !hm.marks) return false; for (var k = 0; k < hm.marks.length; k++) if (hm.marks[k].src === src && (src === "w" || hm.marks[k].i === i)) return true; return false }
    readonly property int remaining: pyr.filter(function(c) { return c }).length
    readonly property bool stuck: pyr.length > 0 && P.status(pyr, stock, waste, passes) === "stuck"
    function rowOf(i) { return P.rowOf(i) }
    function free(i) { return P.free(pyr, i) }
    function val(c) { return c.r }
    function newGame() { hints = 0; var d = C.deck(1); pyr = d.splice(0, 28); stock = d; waste = []; sel = null; passes = 0; score = 0 }
    function card(s) { return s.src === "p" ? pyr[s.i] : waste[waste.length - 1] }
    function remove(list) {
        var p = pyr.slice(), w = waste.slice()
        list.forEach(function(s) { if (s.src === "p") p[s.i] = null; else w.pop() })
        pyr = p; waste = w; score += list.length * 5; sel = null
        if (!p.some(function(c) { return c })) score += 100
    }
    function pick(s) {
        var c = card(s); if (!c) return
        if (c.r === 13) { remove([s]); return }
        if (!sel) { sel = s; return }
        if (sel.src === s.src && sel.i === s.i) { sel = null; return }
        if (val(card(sel)) + c.r === 13) remove([sel, s]); else sel = s
    }
    function drawCard() { sel = null
        if (stock.length) { var s = stock.slice(), w = waste.slice(); w.push(s.pop()); stock = s; waste = w }
        else if (passes < 2 && waste.length) { stock = waste.slice().reverse(); waste = []; passes++ } }
    Component.onCompleted: { newGame(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    AppHeader { id: hd; title: root.t("Pyramid"); note: py.remaining === 0 ? root.t("CLEARED · %1", py.score) + py.hintNote : py.stuck ? root.t("NO MOVES LEFT") : root.t("%1 PTS · %2 LEFT", py.score, py.remaining) }
    Serif { id: hint; anchors.top: hd.bottom; anchors.topMargin: 4; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(28); color: py.stuck || py.hmText ? root.accent : "#777"
            text: py.hmText ? py.hmText : py.stuck ? root.t("No moves left. Start again.") : root.t("Pair uncovered cards that add up to 13 · J 11, Q 12, K alone") }
    Item {
        id: pyrBox; anchors.top: hint.bottom; anchors.topMargin: 20; width: 858; height: 760
        Repeater { model: 28
            Card { readonly property int r: py.rowOf(index); readonly property int k: index - r * (r + 1) / 2
                   visible: py.pyr[index] !== null && py.pyr[index] !== undefined
                   x: 429 - (r + 1) * 58 + k * 116 + 4; y: r * 92; s: 0.9
                   rank: visible ? py.pyr[index].r : 1; suit: visible ? py.pyr[index].s : 0
                   Rectangle { anchors.fill: parent; radius: 10; color: "white"; opacity: 0.45; visible: !py.free(index) }
                   picked: py.sel !== null && py.sel.src === "p" && py.sel.i === index
                   Rectangle { visible: py.marked("p", index); anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                   MouseArea { anchors.fill: parent; onClicked: if (py.free(index)) py.pick({ src: "p", i: index }) } } }
    }
    Row { anchors.top: pyrBox.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 60
        Item { width: 160; height: 224
            Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border.color: "#bbb"; border.width: 3
                Text { anchors.centerIn: parent; text: py.passes < 2 ? "↻" : "×"; font.family: "Noto Sans"; font.pixelSize: 70; color: "#bbb" } }
            Card { visible: py.stock.length > 0; up: false; s: 1.33 }
            Rectangle { visible: py.hm !== null && py.hm.draw === true; anchors.fill: parent; anchors.margins: -6; radius: 18; color: "transparent"; border.width: 5; border.color: root.accent }
            Caps { anchors.top: parent.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; text: root.t("%1 · %2 REDEALS", py.stock.length, 2 - py.passes); color: "#777"; font.pixelSize: root.fs(18) }
            MouseArea { anchors.fill: parent; onClicked: py.drawCard() } }
        Item { width: 160; height: 224
            Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border.color: "#ddd"; border.width: 3 }
            Card { visible: py.waste.length > 0; readonly property var c: py.waste[py.waste.length - 1]; rank: c ? c.r : 1; suit: c ? c.s : 0; s: 1.33
                   picked: py.sel !== null && py.sel.src === "w" }
            Rectangle { visible: py.marked("w", 0); anchors.fill: parent; anchors.margins: -6; radius: 18; color: "transparent"; border.width: 5; border.color: root.accent }
            MouseArea { anchors.fill: parent; onClicked: if (py.waste.length) py.pick({ src: "w" }) } }
    }
    Row { anchors.bottom: parent.bottom; spacing: 18
        NewBtn { width: py.hintOn ? 566 : 858; caption: root.t("New game"); filledWhen: py.remaining === 0 || py.stuck; busy: py.remaining < 28 && py.remaining > 0; onConfirmed: py.newGame() }
        Btn { visible: py.hintOn; width: 274; label: root.t("Hint"); onClicked: py.showHint() } }
}

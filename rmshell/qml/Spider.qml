import QtQuick
import "Cards.js" as C
import "Stuck.js" as ST
Item {
    id: sp
    property int suits: 1
    property var tab: []
    property var stock: []
    property int done: 0
    property var sel: null                    // {col, idx}
    property var undoStack: []
    property int moves: 0
    property string hint: ""
    property var hm: null                    // hinted move (see Stuck.js hint()), marked on the board
    property string hmText: ""
    property int hints: 0
    readonly property string hintNote: hints > 0 ? " \u00b7 " + (hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", hints)) : ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    Timer { id: hmT; interval: 8000; onTriggered: sp.clearHm() }
    function clearHm() { hm = null; hmText = "" }
    onSelChanged: clearHm()
    function showHint() {
        if (done === 8) return
        var h = ST.hint("spider", { tab: tab, stock: stock, done: done }, {})
        if (h.mv && !hmText) hints++
        hm = h.mv; hmText = root.t(h.text); hmT.restart()
        // t: "Deal a new row from the stock"
        // t: "Move the %1"
        // t: "Move the %1 onto the %2"
        // t: "Move the %1 onto the %2 and turn up a card"
        // t: "Move the %1 to an empty column"
        // t: "Move the %1 to an empty column and turn up a card"
        // t: "No hint: no clear next step. Try Undo or a different order."
        // t: "No moves left that get you anywhere. Undo or deal again."
    }
    function hmCard(c, i) { return hm !== null && ((hm.from.k === "tab" && hm.from.c === c && i >= hm.from.i) || (hm.to && hm.to.k === "tab" && hm.to.c === c && i === tab[c].length - 1)) }
    function hmEmpty(c) { return hm !== null && hm.to && hm.to.k === "tab" && hm.to.c === c && tab[c].length === 0 }
    // stuck: no sequence of moves gets anywhere (bounded search in Stuck.js, run once after each change)
    property bool stuck: false
    Timer { id: stuckT; interval: 60; running: true
        onTriggered: sp.stuck = !(sp.done === 8) && ST.spider({ tab: sp.tab, stock: sp.stock, done: sp.done }).stuck }
    function save() { clearHm(); stuck = false; stuckT.restart(); sys.writeData("spider", JSON.stringify({ tab: tab, stock: stock, done: done, moves: moves, suits: suits })) }
    function newGame() { hints = 0;
        var d = []
        for (var k = 0; k < 8; k++) { var su = suits === 1 ? 0 : suits === 2 ? (k % 2 ? 1 : 0) : k % 4; for (var r = 1; r <= 13; r++) d.push({ r: r, s: su }) }
        for (var i = d.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var x = d[i]; d[i] = d[j]; d[j] = x }
        var t = []; for (var c = 0; c < 10; c++) { t.push([]); var n = c < 4 ? 6 : 5; for (var m = 0; m < n; m++) { var card = d.pop(); card.up = m === n - 1; t[c].push(card) } }
        tab = t; stock = d; done = 0; sel = null; undoStack = []; moves = 0; save()
    }
    function snap() { var u = undoStack.slice(); u.push(JSON.stringify({ tab: tab, stock: stock, done: done, moves: moves })); undoStack = u.slice(-40) }
    function runStart(c) { var col = tab[c], i = col.length - 1; if (i < 0) return -1; while (i > 0 && col[i - 1].up && col[i - 1].s === col[i].s && col[i - 1].r === col[i].r + 1) i--; return i }
    function movable(c, i) { var col = tab[c]; if (!col[i] || !col[i].up) return false; for (var k = i; k < col.length - 1; k++) if (col[k + 1].s !== col[k].s || col[k + 1].r !== col[k].r - 1) return false; return true }
    function tidy(t) {                         // flip tops, remove completed K..A runs
        var d = done
        for (var c = 0; c < 10; c++) { var col = t[c]
            if (col.length >= 13) { var ok = true, base = col.length - 13
                for (var k = 0; k < 13; k++) { var cd = col[base + k]; if (!cd.up || cd.r !== 13 - k || cd.s !== col[base].s) { ok = false; break } }
                if (ok) { t[c] = col.slice(0, base); d++ } }
            if (t[c].length) t[c][t[c].length - 1].up = true }
        done = d; return t
    }
    function tap(c, i) {
        if (sel) {
            if (sel.col === c) { sel = null; return }
            if (sel.col !== c) {
                var moving = tab[sel.col].slice(sel.idx), top = tab[c][tab[c].length - 1]
                if (!top || top.r === moving[0].r + 1) {
                    snap(); var t = JSON.parse(JSON.stringify(tab)); t[sel.col] = t[sel.col].slice(0, sel.idx); t[c] = t[c].concat(moving)
                    tab = tidy(t); moves++; sel = null; save(); return
                }
                hint = root.t("Needs a %1 or an empty column", ["", "", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][moving[0].r]); hintT.restart()
            }
            sel = null; if (i < 0) return
        }
        if (i >= 0 && movable(c, i)) sel = { col: c, idx: i }
        else if (i >= 0 && tab[c][i].up) { hint = root.t("Only a same-suit run can move together"); hintT.restart() }
    }
    function dealRow() {
        if (!stock.length) return
        if (tab.some(function(col) { return !col.length })) { hint = root.t("Fill every column before dealing"); hintT.restart(); return }
        snap(); var t = JSON.parse(JSON.stringify(tab)), s = stock.slice()
        for (var c = 0; c < 10; c++) { var card = s.pop(); card.up = true; t[c].push(card) }
        stock = s; tab = tidy(t); moves++; sel = null; save()
    }
    Timer { id: hintT; interval: 3500; onTriggered: sp.hint = "" }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("spider") || "null"); if (o && o.tab) { tab = o.tab; stock = o.stock; done = o.done; moves = o.moves; suits = o.suits || 1 } else newGame() } catch (e) { newGame() }
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    AppHeader { id: hd; title: root.t("Spider"); note: sp.done === 8 ? root.t("SOLVED · %1 MOVES", sp.moves) + sp.hintNote : sp.stuck ? root.t("NO MOVES LEFT") : root.t("%1/8 RUNS · %2 MOVES", sp.done, sp.moves) }
    Item {
        id: tableau; anchors.top: hd.bottom; anchors.topMargin: 14; width: 858; height: 1250
        Repeater { model: 10
            Item {
                readonly property int c: index
                readonly property var col: sp.tab[index] || []
                readonly property real step: col.length > 16 ? 36 : 46
                x: index * 86; width: 82; height: parent.height
                Rectangle { width: 82; height: 115; radius: 8; color: "transparent"; border.color: sp.hmEmpty(parent.c) ? root.accent : "#ddd"; border.width: sp.hmEmpty(parent.c) ? 5 : 2 }
                MouseArea { anchors.fill: parent; onClicked: sp.tap(parent.c, -1) }
                Repeater { model: parent.col
                    Card { readonly property real yy: { var y = 0; for (var k = 0; k < index; k++) y += parent.col[k].up ? parent.step : 16; return y }
                           y: yy; rank: modelData.r; suit: modelData.s; up: modelData.up; s: 0.68
                           picked: sp.sel !== null && sp.sel.col === parent.c && index >= sp.sel.idx
                           Rectangle { visible: sp.hmCard(parent.parent.c, index); anchors.fill: parent; anchors.margins: -4; radius: 10; color: "transparent"; border.width: 5; border.color: root.accent }
                           MouseArea { anchors.fill: parent; onClicked: sp.tap(parent.parent.c, index) } } }
            }
        }
    }
    Caps { anchors.bottom: btns.top; anchors.bottomMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter; text: (sp.hmText || sp.hint || (sp.stuck ? root.t("No moves left that get you anywhere. Undo or deal again.") : "")).toUpperCase(); color: root.accent; font.pixelSize: root.fs(18) }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: sp.hintOn ? 12 : 14
        Btn { width: sp.hintOn ? 220 : 250; size: 28; label: root.t("Deal row (%1)", Math.floor(sp.stock.length / 10)); dim: !sp.stock.length; filled: sp.stock.length > 0; onClicked: sp.dealRow()
              Rectangle { visible: sp.hm !== null && sp.hm.deal === true; anchors.fill: parent; anchors.margins: -6; radius: 18; color: "transparent"; border.width: 5; border.color: root.accent } }
        Btn { width: sp.hintOn ? 140 : 190; size: 28; label: root.t("Undo"); dim: !sp.undoStack.length; onClicked: if (sp.undoStack.length) { var u = sp.undoStack.slice(), o = JSON.parse(u.pop()); sp.tab = o.tab; sp.stock = o.stock; sp.done = o.done; sp.moves = o.moves; sp.undoStack = u; sp.sel = null; sp.save() } }
        NewBtn { width: sp.hintOn ? 150 : 190; size: 26; caption: sp.suits === 1 ? root.t("1 suit") : root.t("%1 suits", sp.suits); busy: sp.moves > 0 && sp.done < 8
                 onConfirmed: { sp.suits = sp.suits === 1 ? 2 : sp.suits === 2 ? 4 : 1; sp.newGame() } }
        NewBtn { width: sp.hintOn ? 140 : 186; size: 28; caption: root.t("New"); filledWhen: sp.stuck; busy: sp.moves > 0 && sp.done < 8; onConfirmed: sp.newGame() }
        Btn { visible: sp.hintOn; width: 140; size: 28; label: root.t("Hint"); onClicked: sp.showHint() } }
}

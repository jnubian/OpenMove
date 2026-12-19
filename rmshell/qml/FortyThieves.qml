import QtQuick
import "Cards.js" as C
import "FortyThieves.js" as FT
import "Stuck.js" as ST
Item {
    id: ft
    property var tab: []
    property var stock: []
    property var waste: []
    property var found: []
    property var sel: null                   // {kind: "waste"} or {kind: "tab", c}
    property var undoStack: []
    property int moves: 0
    property int best: 0
    property int wins: 0
    property bool counted: false
    property string hint: ""
    property var hm: null                    // hinted move (see Stuck.js hint()), marked on the board
    property string hmText: ""
    property int hints: 0
    readonly property string hintNote: hints > 0 ? " \u00b7 " + (hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", hints)) : ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    Timer { id: hmT; interval: 8000; onTriggered: ft.clearHm() }
    function clearHm() { hm = null; hmText = "" }
    onSelChanged: clearHm()
    function showHint() {
        if (isWon()) return
        var h = ST.hint("fortyThieves", { tab: tab, stock: stock, waste: waste, found: found }, {})
        if (h.mv && !hmText) hints++
        hm = h.mv; hmText = root.t(h.text); hmT.restart()
    }
    // hint texts from Stuck.js hint()/describe() (shown through root.t):
    // t: "Move the %1 to the foundation"
    // t: "Move the %1 onto the %2"
    // t: "Move the %1 to an empty column"
    // t: "Move the %1 from the waste to the foundation"
    // t: "Move the %1 from the waste onto the %2"
    // t: "Move the %1 from the waste to an empty column"
    // t: "Draw from the stock"
    // t: "Turn over the stock: then the %1 can be played"
    // t: "No hint: no clear next step. Try Undo or a different order."
    // t: "No moves left that get you anywhere. Undo or deal again."
    function hmCard(c, i) { return hm !== null && ((hm.from.k === "tab" && hm.from.c === c && i >= hm.from.i) || (hm.to && hm.to.k === "tab" && hm.to.c === c && i === tab[c].length - 1)) }
    function hmEmpty(c) { return hm !== null && hm.to && hm.to.k === "tab" && hm.to.c === c && tab[c].length === 0 }
    // stuck: no sequence of moves gets anywhere (bounded search in Stuck.js, run once after each change)
    property bool stuck: false
    Timer { id: stuckT; interval: 60; running: true
        onTriggered: ft.stuck = !(ft.isWon()) && ST.fortyThieves({ tab: ft.tab, stock: ft.stock, waste: ft.waste, found: ft.found }).stuck }
    function st() { return { tab: tab, stock: stock, waste: waste, found: found } }
    function isWon() { return FT.won(st()) }
    function fTop(f) { var p = found[f]; return p && p.length ? p[p.length - 1] : null }
    function save() { clearHm(); stuck = false; stuckT.restart(); sys.writeData("fortythieves", JSON.stringify({ tab: tab, stock: stock, waste: waste, found: found, moves: moves, best: best, wins: wins })) }
    function newGame() { hints = 0; var g = FT.deal(C.deck(2)); tab = g.tab; stock = g.stock; waste = g.waste; found = g.found; sel = null; undoStack = []; moves = 0; counted = false; save() }
    function say(t) { hint = t; hintT.restart() }
    function commit(g, counts) {
        var u = undoStack.slice(); u.push(JSON.stringify({ st: st(), moves: moves })); undoStack = u.slice(-80)
        tab = g.tab; stock = g.stock; waste = g.waste; found = g.found; sel = null
        if (counts) moves++
        if (isWon() && !counted) { counted = true; wins++; if (!best || moves < best) best = moves }
        save()
    }
    function undo() {
        if (!undoStack.length) return
        var u = undoStack.slice(), o = JSON.parse(u.pop()), g = o.st
        tab = g.tab; stock = g.stock; waste = g.waste; found = g.found; moves = o.moves; undoStack = u; sel = null; save()
    }
    // tapping the selected card again sends it to the first foundation it fits
    function selfTap() {
        var r = null
        for (var f = 0; f < 8 && !r; f++) r = FT.move(st(), sel, { kind: "found", f: f })
        if (r) commit(r, true); else sel = null
    }
    function tapTab(c) {
        var col = tab[c]
        if (sel) {
            if (sel.kind === "tab" && sel.c === c) { selfTap(); return }
            var n = FT.move(st(), sel, { kind: "tab", c: c })
            if (n) { commit(n, true); return }
            sel = null
            if (col.length) sel = { kind: "tab", c: c }
            else say(root.t("Only a card of the next lower rank in the same suit can go there"))
            return
        }
        if (col.length) sel = { kind: "tab", c: c }
    }
    function tapWaste() {
        if (sel && sel.kind === "waste") { selfTap(); return }
        sel = null
        if (waste.length) sel = { kind: "waste" }
    }
    function tapFound(f) {
        if (!sel) return
        var r = FT.move(st(), sel, { kind: "found", f: f })
        if (r) commit(r, true); else { say(root.t("Foundations build up by suit from Ace")); sel = null }
    }
    function drawStock() {
        sel = null
        var g = FT.drawStock(st())
        if (g) commit(g, false); else say(root.t("No redeal: the stock is used up"))
    }
    Timer { id: hintT; interval: 3500; onTriggered: ft.hint = "" }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("fortythieves") || "null"); if (o && o.tab) { tab = o.tab; stock = o.stock; waste = o.waste; found = o.found; moves = o.moves; best = o.best || 0; wins = o.wins || 0; counted = isWon() } else newGame() } catch (e) { newGame() }
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    AppHeader { id: hd; title: root.t("Forty Thieves"); note: ft.isWon() ? root.t("SOLVED IN %1", ft.moves) + ft.hintNote : ft.stuck ? root.t("NO MOVES LEFT") : root.t("%1 MOVES", ft.moves) }
    // top row: stock, waste, then the eight foundations
    Item { id: topRow; anchors.top: hd.bottom; anchors.topMargin: 12; width: 858; height: 111
        Repeater { model: 10
            Item { x: index * 85; width: 80; height: 111
                Rectangle { anchors.fill: parent; radius: 8; color: "transparent"; border.color: index === 1 && ft.sel && ft.sel.kind === "waste" ? root.accent : "#bbb"; border.width: 2 }
                Card { visible: index === 0 && ft.stock.length > 0; up: false; s: 0.66 }
                Text { visible: index === 0; anchors.bottom: parent.top; anchors.bottomMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
                       text: ft.stock.length; font.family: root.sans; font.pixelSize: root.fs(18); color: "#777" }
                Card { visible: index === 1 && ft.waste.length > 0
                       rank: visible ? ft.waste[ft.waste.length - 1].r : 1; suit: visible ? ft.waste[ft.waste.length - 1].s : 0; s: 0.66
                       picked: ft.sel !== null && ft.sel.kind === "waste" }
                Card { visible: index >= 2 && ft.fTop(index - 2) !== null
                       rank: visible ? ft.fTop(index - 2).r : 1; suit: visible ? ft.fTop(index - 2).s : 0; s: 0.66 }
                Text { visible: index >= 2 && ft.fTop(index - 2) === null; anchors.centerIn: parent; text: "A"
                       font.family: "Noto Sans"; font.pixelSize: 40; color: "#ccc" }
                Rectangle { visible: ft.hm !== null && ((index === 0 && ft.hm.from.k === "stock") || (index === 1 && ft.hm.from.k === "waste") || (index >= 2 && ft.hm.to !== null && ft.hm.to.k === "found" && ft.hm.to.f === index - 2)); anchors.fill: parent; anchors.margins: -4; radius: 10; color: "transparent"; border.width: 5; border.color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: { if (index === 0) ft.drawStock(); else if (index === 1) ft.tapWaste(); else ft.tapFound(index - 2) } } } } }
    // ten tableau piles
    Item { id: tabl; anchors.top: topRow.bottom; anchors.topMargin: 30; width: 858; height: 960
        Repeater { model: 10
            Item { id: colBox; readonly property int c: index; x: index * 85; width: 80; height: tabl.height
                Rectangle { width: 80; height: 111; radius: 8; color: "transparent"; border.color: ft.hmEmpty(colBox.c) ? root.accent : "#ddd"; border.width: ft.hmEmpty(colBox.c) ? 5 : 2 }
                MouseArea { anchors.fill: parent; onClicked: ft.tapTab(colBox.c) }
                Repeater { model: ft.tab[colBox.c] || []
                    Card { y: index * (ft.tab[colBox.c].length > 12 ? 26 : 40); rank: modelData.r; suit: modelData.s; s: 0.66
                           picked: ft.sel !== null && ft.sel.kind === "tab" && ft.sel.c === colBox.c && index === ft.tab[colBox.c].length - 1
                           Rectangle { visible: ft.hmCard(colBox.c, index); anchors.fill: parent; anchors.margins: -4; radius: 10; color: "transparent"; border.width: 5; border.color: root.accent } } } } } }
    Caps { anchors.bottom: btns.top; anchors.bottomMargin: 12; width: 858; horizontalAlignment: Text.AlignHCenter; text: (ft.hmText || ft.hint || (ft.stuck ? root.t("No moves left that get you anywhere. Undo or deal again.") : "")).toUpperCase(); color: root.accent; font.pixelSize: root.fs(18) }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        NewBtn { width: 274; caption: root.t("New deal"); filledWhen: ft.isWon() || ft.stuck; busy: ft.moves > 0 && !ft.isWon(); onConfirmed: ft.newGame() }
        Btn { width: 274; label: root.t("Undo"); dim: !ft.undoStack.length; onClicked: ft.undo() }
        Btn { visible: ft.hintOn; width: 274; label: root.t("Hint"); onClicked: ft.showHint() } }
}

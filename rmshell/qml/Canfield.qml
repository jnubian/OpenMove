import QtQuick
import "Cards.js" as C
import "Canfield.js" as CF
import "Stuck.js" as ST
Item {
    id: cf
    property var res: []
    property var stock: []
    property var waste: []
    property var found: [[], [], [], []]
    property var tab: []
    property int base: 1
    property var sel: null                   // {kind: "waste"} | {kind: "res"} | {kind: "tab", c, i}
    property var undoStack: []
    property int moves: 0
    property int best: 0
    property int wins: 0
    property string hint: ""
    property var hm: null                    // hinted move (see Stuck.js hint()), marked on the board
    property string hmText: ""
    property int hints: 0
    readonly property string hintNote: hints > 0 ? " \u00b7 " + (hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", hints)) : ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    Timer { id: hmT; interval: 8000; onTriggered: cf.clearHm() }
    function clearHm() { hm = null; hmText = "" }
    onSelChanged: clearHm()
    function showHint() {
        if (isWon()) return
        var h = ST.hint("canfield", { res: res, stock: stock, waste: waste, tab: tab, found: found, base: base }, {})
        if (h.mv && !hmText) hints++
        // hint lines from Stuck.js describe():
        // t: "Draw from the stock"  // t: "Turn over the stock: then the %1 can be played"  // t: "Move the %1"
        // t: "Move the %1 to the foundation"  // t: "Move the %1 onto the %2"  // t: "Move the %1 to an empty column"
        // t: "Move the %1 from the waste to the foundation"  // t: "Move the %1 from the waste onto the %2"  // t: "Move the %1 from the waste to an empty column"
        // t: "Move the %1 from the reserve to the foundation"  // t: "Move the %1 from the reserve onto the %2"  // t: "Move the %1 from the reserve to an empty column"
        // t: "No hint: no clear next step. Try Undo or a different order."  // t: "No moves left that get you anywhere. Undo or deal again."
        hm = h.mv; hmText = root.t(h.text); hmT.restart()
    }
    function hmCard(c, i) { return hm !== null && ((hm.from.k === "tab" && hm.from.c === c && i >= hm.from.i) || (hm.to && hm.to.k === "tab" && hm.to.c === c && i === tab[c].length - 1)) }
    function hmEmpty(c) { return hm !== null && hm.to && hm.to.k === "tab" && hm.to.c === c && tab[c].length === 0 }
    // stuck: no sequence of moves gets anywhere (bounded search in Stuck.js, run once after each change)
    property bool stuck: false
    Timer { id: stuckT; interval: 60; running: true
        onTriggered: cf.stuck = !(cf.isWon()) && ST.canfield({ res: cf.res, stock: cf.stock, waste: cf.waste, tab: cf.tab, found: cf.found, base: cf.base }).stuck }
    readonly property var rankNames: ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
    function st() { return { res: res, stock: stock, waste: waste, found: found, tab: tab, base: base } }
    function isWon() { return CF.won(st()) }
    function save() { clearHm(); stuck = false; stuckT.restart(); sys.writeData("canfield", JSON.stringify({ res: res, stock: stock, waste: waste, found: found, tab: tab, base: base, moves: moves, best: best, wins: wins })) }
    function newGame() { hints = 0; var g = CF.deal(C.deck(1)); res = g.res; stock = g.stock; waste = g.waste; found = g.found; tab = g.tab; base = g.base; sel = null; undoStack = []; moves = 0; save() }
    function say(t) { hint = t; hintT.restart() }
    function commit(g, counts) {
        var u = undoStack.slice(); u.push(JSON.stringify({ st: st(), moves: moves })); undoStack = u.slice(-80)
        res = g.res; stock = g.stock; waste = g.waste; found = g.found; tab = g.tab; sel = null
        if (counts) moves++
        if (isWon()) { wins++; if (!best || moves < best) best = moves }
        save()
    }
    function undo() {
        if (!undoStack.length) return
        if (isWon()) wins = Math.max(0, wins - 1)
        var u = undoStack.slice(), o = JSON.parse(u.pop()), g = o.st
        res = g.res; stock = g.stock; waste = g.waste; found = g.found; tab = g.tab; base = g.base; moves = o.moves; undoStack = u; sel = null; save()
    }
    function sameSrc(a, b) { return a.kind === b.kind && (a.kind !== "tab" || (a.c === b.c && a.i === b.i)) }
    // a second tap on the selected card sends it to a foundation
    function selfTap() {
        var r = null
        for (var f = 0; f < 4 && !r; f++) r = CF.move(st(), sel, { kind: "found", f: f })
        if (r) commit(r, true); else sel = null
    }
    function tapWaste() {
        if (sel && sel.kind === "waste") { selfTap(); return }
        sel = null
        if (waste.length) sel = { kind: "waste" }
    }
    function tapRes() {
        if (sel && sel.kind === "res") { selfTap(); return }
        sel = null
        if (res.length) sel = { kind: "res" }
    }
    function tapTab(c, i) {
        var col = tab[c]
        if (sel) {
            if (i >= 0 && sel.kind === "tab" && sel.c === c && sel.i === i) { selfTap(); return }
            var n = CF.move(st(), sel, { kind: "tab", c: c })
            if (n) { commit(n, true); return }
            sel = null
        }
        if (i >= 0) {
            if (CF.validRun(col, i)) sel = { kind: "tab", c: c, i: i }
            else say(root.t("Only runs that count down and alternate colour can move"))
        }
    }
    function tapFound(f) {
        if (!sel) return
        var n = CF.move(st(), sel, { kind: "found", f: f })
        if (n) commit(n, true); else { say(root.t("Foundations take one card at a time, rising by suit")); sel = null }
    }
    function drawStock() {
        sel = null
        var g = CF.drawStock(st())
        if (g) commit(g, false)
    }
    Timer { id: hintT; interval: 3500; onTriggered: cf.hint = "" }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("canfield") || "null"); if (o && o.tab) { res = o.res; stock = o.stock; waste = o.waste; found = o.found; tab = o.tab; base = o.base; moves = o.moves; best = o.best || 0; wins = o.wins || 0 } else newGame() } catch (e) { newGame() }
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    AppHeader { id: hd; title: root.t("Canfield"); note: cf.isWon() ? root.t("SOLVED IN %1", cf.moves) + cf.hintNote : cf.stuck ? root.t("NO MOVES LEFT") : root.t("%1 MOVES · BEST %2", cf.moves, cf.best || "-") }
    // top row: reserve, stock, waste, gap, four foundations
    Item { id: topRow; anchors.top: hd.bottom; anchors.topMargin: 12; width: 858; height: 155
        Repeater { model: 7
            Item { x: index * 122; width: 110; height: 155
                Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.color: "#bbb"; border.width: 2 }
                // reserve: its top card is face up, the rest stay hidden
                Card { visible: index === 0 && cf.res.length > 0; up: true; s: 0.92
                       rank: visible ? cf.res[cf.res.length - 1].r : 1; suit: visible ? cf.res[cf.res.length - 1].s : 0
                       picked: cf.sel !== null && cf.sel.kind === "res" }
                Text { visible: index === 0; anchors.bottom: parent.bottom; anchors.bottomMargin: -26; anchors.horizontalCenter: parent.horizontalCenter
                       text: root.t("%1 in reserve", cf.res.length); font.family: root.sans; font.pixelSize: root.fs(18); color: "#555" }
                // stock (face down) or a redeal marker
                Card { visible: index === 1 && cf.stock.length > 0; up: false; s: 0.92 }
                Text { visible: index === 1 && cf.stock.length === 0; anchors.centerIn: parent; text: cf.waste.length ? root.t("REDEAL") : ""
                       font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; color: "#777" }
                // waste: top card only
                Card { visible: index === 2 && cf.waste.length > 0
                       rank: visible ? cf.waste[cf.waste.length - 1].r : 1; suit: visible ? cf.waste[cf.waste.length - 1].s : 0; s: 0.92
                       picked: cf.sel !== null && cf.sel.kind === "waste" }
                // foundation: top card, or the base rank waiting to start it
                Card { visible: index >= 3 && cf.found[index - 3].length > 0
                       rank: visible ? cf.found[index - 3][cf.found[index - 3].length - 1].r : 1
                       suit: visible ? cf.found[index - 3][cf.found[index - 3].length - 1].s : 0; s: 0.92 }
                Text { visible: index >= 3 && cf.found[index - 3].length === 0; anchors.centerIn: parent; text: cf.rankNames[cf.base]
                       font.family: root.serif; font.pixelSize: root.fs(62); color: "#ccc" }
                Rectangle { visible: cf.hm !== null && ((index === 0 && cf.hm.from.k === "res") || (index === 1 && cf.hm.from.k === "stock") || (index === 2 && cf.hm.from.k === "waste") || (index >= 3 && cf.hm.to !== null && cf.hm.to.k === "found" && cf.hm.to.f === index - 3)); anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                MouseArea { anchors.fill: parent
                    onClicked: { if (index === 0) cf.tapRes(); else if (index === 1) cf.drawStock(); else if (index === 2) cf.tapWaste(); else if (index >= 3) cf.tapFound(index - 3) } } } } }
    // four tableau piles
    Item { id: tabl; anchors.top: topRow.bottom; anchors.topMargin: 44; width: 858; height: 900
        Repeater { model: 4
            Item { id: colBox; readonly property int c: index; x: index * 122; width: 110; height: tabl.height
                Rectangle { width: 110; height: 155; radius: 10; color: "transparent"; border.color: cf.hmEmpty(colBox.c) ? root.accent : "#ddd"; border.width: cf.hmEmpty(colBox.c) ? 5 : 2 }
                MouseArea { anchors.fill: parent; onClicked: cf.tapTab(colBox.c, -1) }
                Repeater { model: cf.tab[colBox.c] || []
                    Card { y: index * 36; rank: modelData.r; suit: modelData.s; s: 0.92
                           picked: cf.sel !== null && cf.sel.kind === "tab" && cf.sel.c === colBox.c && index >= cf.sel.i
                           Rectangle { visible: cf.hmCard(colBox.c, index); anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                           MouseArea { anchors.fill: parent; onClicked: cf.tapTab(colBox.c, index) } } } } } }
    Caps { anchors.bottom: btns.top; anchors.bottomMargin: 12; width: 858; horizontalAlignment: Text.AlignHCenter; text: (cf.hmText || cf.hint || (cf.stuck ? root.t("No moves left that get you anywhere. Undo or deal again.") : "")).toUpperCase(); color: root.accent; font.pixelSize: root.fs(17) }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        NewBtn { width: 274; caption: root.t("New deal"); filledWhen: cf.isWon() || cf.stuck; busy: cf.moves > 0 && !cf.isWon(); onConfirmed: cf.newGame() }
        Btn { width: 274; label: root.t("Undo"); dim: !cf.undoStack.length; onClicked: cf.undo() }
        Btn { visible: cf.hintOn; width: 274; label: root.t("Hint"); onClicked: cf.showHint() } }
}

import QtQuick
import "Cards.js" as C
import "Stuck.js" as ST
Item {
    id: fc
    property var tab: []
    property var cells: [null, null, null, null]
    property var found: [[], [], [], []]
    property var sel: null                    // {src: "tab"|"cell", col, idx}
    property var undoStack: []
    property int moves: 0
    property string hint: ""
    property var hm: null                    // hinted move (see Stuck.js hint()), marked on the board
    property string hmText: ""
    property int hints: 0
    readonly property string hintNote: hints > 0 ? " \u00b7 " + (hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", hints)) : ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    Timer { id: hmT; interval: 8000; onTriggered: fc.clearHm() }
    function clearHm() { hm = null; hmText = "" }
    onSelChanged: clearHm()
    function showHint() {
        if (won) return
        var h = ST.hint("freecell", { tab: tab, cells: cells, found: found }, {})
        if (h.mv && !hmText) hints++
        // hint lines from Stuck.js describe():
        // t: "Move the %1 to the foundation"  // t: "Move the %1 to a free cell"  // t: "Move the %1 onto the %2"  // t: "Move the %1 to an empty column"
        // t: "No hint: no clear next step. Try Undo or a different order."  // t: "No moves left that get you anywhere. Undo or deal again."
        hm = h.mv; hmText = root.t(h.text); hmT.restart()
    }
    function hmCard(c, i) { return hm !== null && ((hm.from.k === "tab" && hm.from.c === c && i >= hm.from.i) || (hm.to && hm.to.k === "tab" && hm.to.c === c && i === tab[c].length - 1)) }
    function hmEmpty(c) { return hm !== null && hm.to && hm.to.k === "tab" && hm.to.c === c && tab[c].length === 0 }
    function hmCell(i) { if (hm === null) return false; if (hm.from.k === "cell" && cells[i] && cells[i].s * 13 + cells[i].r - 1 === hm.from.v) return true
        return hm.to !== null && hm.to.k === "cell" && i === cells.indexOf(null) }
    // stuck: no sequence of moves gets anywhere (bounded search in Stuck.js, run once after each change)
    property bool stuck: false
    Timer { id: stuckT; interval: 60; running: true
        onTriggered: fc.stuck = !(fc.won) && ST.freecell({ tab: fc.tab, cells: fc.cells, found: fc.found }).stuck }
    readonly property bool won: found.every(function(f) { return f.length === 13 })
    function red(c) { return c.s === 1 || c.s === 2 }
    function save() { clearHm(); stuck = false; stuckT.restart(); sys.writeData("freecell", JSON.stringify({ tab: tab, cells: cells, found: found, moves: moves })) }
    function newGame() { hints = 0; var d = C.deck(1), t = [[], [], [], [], [], [], [], []]; for (var i = 0; i < 52; i++) t[i % 8].push(d[i])
                         tab = t; cells = [null, null, null, null]; found = [[], [], [], []]; sel = null; undoStack = []; moves = 0; save() }
    property bool batch: false
    function snap() { if (batch) return; var u = undoStack.slice(); u.push(JSON.stringify({ tab: tab, cells: cells, found: found, moves: moves })); undoStack = u.slice(-60) }
    function cap(toEmpty) { var free = cells.filter(function(x) { return !x }).length, empty = tab.filter(function(c) { return !c.length }).length - (toEmpty ? 1 : 0); return (free + 1) * Math.pow(2, Math.max(0, empty)) }
    function seq(c, i) { var col = tab[c]; for (var k = i; k < col.length - 1; k++) if (red(col[k]) === red(col[k + 1]) || col[k].r !== col[k + 1].r + 1) return false; return true }
    function picked() { return !sel ? [] : sel.src === "cell" ? [cells[sel.col]] : tab[sel.col].slice(sel.idx) }
    function take() { var t = JSON.parse(JSON.stringify(tab)), ce = cells.slice(); if (sel.src === "cell") ce[sel.col] = null; else t[sel.col] = t[sel.col].slice(0, sel.idx); return [t, ce] }
    function commit(t, ce, f) { tab = t; cells = ce; if (f) found = f; moves++; sel = null; if (!batch) save() }
    function toTab(c) {
        var mv = picked(); if (!mv.length || (sel.src === "tab" && sel.col === c)) return false
        var top = tab[c][tab[c].length - 1]
        if (top && !(red(top) !== red(mv[0]) && top.r === mv[0].r + 1)) { hint = root.t("Needs the opposite colour, one rank higher"); hintT.restart(); return false }
        if (mv.length > cap(!top)) { hint = root.t("Only %1 cards can move at once now", cap(!top)); hintT.restart(); return false }
        snap(); var r = take(); r[0][c] = r[0][c].concat(mv); commit(r[0], r[1]); return true
    }
    function toCell(k) { var mv = picked(); if (mv.length !== 1 || cells[k]) return false; snap(); var r = take(); r[1][k] = mv[0]; commit(r[0], r[1]); return true }
    function toFound() { var mv = picked(); if (mv.length !== 1) return false; var c = mv[0], f = found[c.s]
        if (!(f.length ? f[f.length - 1].r === c.r - 1 : c.r === 1)) return false
        snap(); var r = take(), nf = JSON.parse(JSON.stringify(found)); nf[c.s].push(c); commit(r[0], r[1], nf); return true }
    function autoAll() { var again = true, m0 = moves; snap(); batch = true; while (again) { again = false
        for (var c = 0; c < 8 && !again; c++) if (tab[c].length) { sel = { src: "tab", col: c, idx: tab[c].length - 1 }; if (toFound()) again = true }
        for (var k = 0; k < 4 && !again; k++) if (cells[k]) { sel = { src: "cell", col: k }; if (toFound()) again = true } } batch = false; sel = null
        if (moves === m0) { var u = undoStack.slice(); u.pop(); undoStack = u } else save() }
    function tapTab(c, i) {
        if (sel) { if (sel.src === "tab" && sel.col === c && sel.idx === i) { if (!toFound()) { var k = cells.indexOf(null); if (k < 0 || !toCell(k)) sel = null } return }
                   if (toTab(c)) return }
        if (i >= 0 && seq(c, i)) sel = { src: "tab", col: c, idx: i }; else { sel = null; if (i >= 0) { hint = root.t("That isn't an ordered run"); hintT.restart() } }
    }
    Timer { id: hintT; interval: 3500; onTriggered: fc.hint = "" }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("freecell") || "null"); if (o && o.tab) { tab = o.tab; cells = o.cells; found = o.found; moves = o.moves } else newGame() } catch (e) { newGame() }
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    AppHeader { id: hd; title: root.t("FreeCell"); note: fc.won ? root.t("SOLVED IN %1", fc.moves) + fc.hintNote : fc.stuck ? root.t("NO MOVES LEFT") : root.t("%1 MOVES", fc.moves) }
    Row { id: topRow; anchors.top: hd.bottom; anchors.topMargin: 10; spacing: 6
        Repeater { model: 4
            Item { width: 102; height: 143
                Rectangle { anchors.fill: parent; radius: 10; color: "#eef3fb"; border.color: "#8fb0e6"; border.width: 3 }
                Card { visible: fc.cells[index] !== null; rank: visible ? fc.cells[index].r : 1; suit: visible ? fc.cells[index].s : 0; s: 0.85
                       picked: fc.sel !== null && fc.sel.src === "cell" && fc.sel.col === index }
                Rectangle { visible: fc.hmCell(index); anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: { if (fc.sel && fc.sel.src === "cell" && fc.sel.col === index) { if (!fc.toFound()) fc.sel = null }
                                                               else if (fc.sel && !fc.cells[index]) fc.toCell(index)
                                                               else if (fc.cells[index]) fc.sel = { src: "cell", col: index } } } } }
        Item { width: -6; height: 1 }
        Repeater { model: 4
            Item { width: 102; height: 143
                Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.color: "#bbb"; border.width: 3
                    Text { anchors.centerIn: parent; text: ["♠", "♥", "♦", "♣"][index]; font.family: "Noto Sans"; font.pixelSize: 56; color: "#ccc" } }
                Card { visible: fc.found[index].length > 0; readonly property var c: fc.found[index][fc.found[index].length - 1]; rank: c ? c.r : 1; suit: c ? c.s : 0; s: 0.85 }
                Rectangle { visible: fc.hm !== null && fc.hm.to !== null && fc.hm.to.k === "found" && fc.hm.to.f === index; anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: if (fc.sel) { if (!fc.toFound()) fc.sel = null } } } } }
    Item {
        id: tableau; anchors.top: topRow.bottom; anchors.topMargin: 18; width: 858; height: 1200
        Repeater { model: 8
            Item { readonly property int c: index; readonly property var col: fc.tab[index] || []
                readonly property real step: col.length > 14 ? 40 : 52
                x: index * 108; width: 102; height: parent.height
                Rectangle { width: 102; height: 143; radius: 10; color: "transparent"; border.color: fc.hmEmpty(parent.c) ? root.accent : "#ddd"; border.width: fc.hmEmpty(parent.c) ? 5 : 2 }
                MouseArea { anchors.fill: parent; onClicked: fc.tapTab(parent.c, -1) }
                Repeater { model: parent.col
                    Card { y: index * parent.step; rank: modelData.r; suit: modelData.s; s: 0.85
                           picked: fc.sel !== null && fc.sel.src === "tab" && fc.sel.col === parent.c && index >= fc.sel.idx
                           Rectangle { visible: fc.hmCard(parent.parent.c, index); anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                           MouseArea { anchors.fill: parent; onClicked: fc.tapTab(parent.parent.c, index) } } } } }
    }
    Caps { anchors.bottom: btns.top; anchors.bottomMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter; text: (fc.hmText || fc.hint || (fc.stuck ? root.t("No moves left that get you anywhere. Undo or deal again.") : "")).toUpperCase(); color: root.accent; font.pixelSize: root.fs(19) }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        NewBtn { width: fc.hintOn ? 201 : 274; caption: root.t("New deal"); filledWhen: fc.won || fc.stuck; busy: fc.moves > 0 && !fc.won; onConfirmed: fc.newGame() }
        Btn { width: fc.hintOn ? 201 : 274; label: root.t("Undo"); dim: !fc.undoStack.length; onClicked: if (fc.undoStack.length) { var u = fc.undoStack.slice(), o = JSON.parse(u.pop()); fc.tab = o.tab; fc.cells = o.cells; fc.found = o.found; fc.moves = o.moves; fc.undoStack = u; fc.sel = null; fc.save() } }
        Btn { width: fc.hintOn ? 201 : 274; label: root.t("Auto home"); onClicked: fc.autoAll() }
        Btn { visible: fc.hintOn; width: 201; label: root.t("Hint"); onClicked: fc.showHint() } }
}

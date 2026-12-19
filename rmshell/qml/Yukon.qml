import QtQuick
import "Cards.js" as C
import "Yukon.js" as Y
import "Stuck.js" as ST
Item {
    id: yk
    property var tab: []
    property var found: [[], [], [], []]
    property var sel: null                   // {col, idx}: a face-up run starting at idx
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
    Timer { id: hmT; interval: 8000; onTriggered: yk.clearHm() }
    function clearHm() { hm = null; hmText = "" }
    onSelChanged: clearHm()
    function showHint() {
        if (isWon()) return
        var h = ST.hint("yukon", { tab: tab, found: found }, {})
        if (h.mv && !hmText) hints++
        // hint lines from Stuck.js describe():
        // t: "Move the %1"  // t: "Move the %1 and turn up a card"
        // t: "Move the %1 to the foundation"  // t: "Move the %1 to the foundation and turn up a card"
        // t: "Move the %1 onto the %2"  // t: "Move the %1 onto the %2 and turn up a card"
        // t: "Move the %1 to an empty column"  // t: "Move the %1 to an empty column and turn up a card"
        // t: "No hint: no clear next step. Try Undo or a different order."  // t: "No moves left that get you anywhere. Undo or deal again."
        hm = h.mv; hmText = root.t(h.text); hmT.restart()
    }
    function hmCard(c, i) { return hm !== null && ((hm.from.k === "tab" && hm.from.c === c && i >= hm.from.i) || (hm.to && hm.to.k === "tab" && hm.to.c === c && i === tab[c].length - 1)) }
    function hmEmpty(c) { return hm !== null && hm.to && hm.to.k === "tab" && hm.to.c === c && tab[c].length === 0 }
    // stuck: no sequence of moves gets anywhere (bounded search in Stuck.js, run once after each change)
    property bool stuck: false
    Timer { id: stuckT; interval: 60; running: true
        onTriggered: yk.stuck = !(yk.isWon()) && ST.yukon({ tab: yk.tab, found: yk.found }).stuck }
    function isWon() { return found.every(function(f) { return f.length === 13 }) }
    function save() { clearHm(); stuck = false; stuckT.restart(); sys.writeData("yukon", JSON.stringify({ tab: tab, found: found, moves: moves, best: best, wins: wins })) }
    function newGame() { hints = 0; tab = Y.deal(C.deck(1)); found = [[], [], [], []]; sel = null; undoStack = []; moves = 0; save() }
    function say(t) { hint = t; hintT.restart() }
    function commit(t, f) {
        var u = undoStack.slice(); u.push(JSON.stringify({ tab: tab, found: found, moves: moves })); undoStack = u.slice(-80)
        tab = t; found = f; moves++; sel = null
        if (isWon()) { wins++; if (!best || moves < best) best = moves }
        save()
    }
    function undo() {
        if (!undoStack.length) return
        var u = undoStack.slice(), o = JSON.parse(u.pop())
        tab = o.tab; found = o.found; moves = o.moves; undoStack = u; sel = null; save()
    }
    function fTop(f) { var p = found[f]; return p.length ? p[p.length - 1] : null }
    function yOf(c, k) { var col = tab[c] || [], y = 0; for (var j = 0; j < k; j++) y += col[j].up ? 44 : 22; return y }
    // tap a card (i >= 0) or the empty area of column c (i = -1)
    function tapCol(c, i) {
        var col = tab[c]
        if (i >= 0 && !col[i].up) return
        if (sel) {
            if (sel.col === c && i === sel.idx) {          // tapped the selected card again: try the foundation
                var r = sel.idx === col.length - 1 ? Y.moveToFound(tab, found, c) : null
                if (r) commit(r.tab, r.found); else sel = null
                return
            }
            if (sel.col !== c) {
                var t = Y.moveToCol(tab, sel.col, sel.idx, c)
                if (t) commit(t, found); else { say(root.t("That card can't go there")); sel = null }
                return
            }
            sel = null
        }
        if (i >= 0) {
            if (col[i].up) sel = { col: c, idx: i }
            else say(root.t("Face-down cards can't move"))
        }
    }
    function tapFound(f) {
        if (!sel) return
        var col = tab[sel.col]
        if (sel.idx !== col.length - 1) { say(root.t("Only a single top card can go to a foundation")); sel = null; return }
        if (col[col.length - 1].s !== f) { say(root.t("That foundation is for another suit")); sel = null; return }
        var r = Y.moveToFound(tab, found, sel.col)
        if (r) commit(r.tab, r.found); else { say(root.t("That card needs to be the next rank up")); sel = null }
    }
    Timer { id: hintT; interval: 3500; onTriggered: yk.hint = "" }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("yukon") || "null"); if (o && o.tab) { tab = o.tab; found = o.found; moves = o.moves; best = o.best || 0; wins = o.wins || 0 } else newGame() } catch (e) { newGame() }
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    AppHeader { id: hd; title: root.t("Yukon"); note: yk.isWon() ? root.t("SOLVED IN %1", yk.moves) + yk.hintNote : yk.stuck ? root.t("NO MOVES LEFT") : root.t("%1 MOVES · BEST %2", yk.moves, yk.best || "-") }
    // foundations, one per suit (spades, hearts, diamonds, clubs)
    Row { id: fRow; anchors.top: hd.bottom; anchors.topMargin: 12; x: 8; spacing: 11
        Repeater { model: 4
            Item { width: 110; height: 155
                Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.color: "#bbb"; border.width: 2 }
                Text { visible: yk.fTop(index) === null; anchors.centerIn: parent; text: ["♠", "♥", "♦", "♣"][index]
                       font.family: "Noto Sans"; font.pixelSize: 56; color: index === 1 || index === 2 ? "#e9b3b6" : "#ccc" }
                Card { visible: yk.fTop(index) !== null; rank: visible ? yk.fTop(index).r : 1; suit: index; s: 0.92 }
                Rectangle { visible: yk.hm !== null && yk.hm.to !== null && yk.hm.to.k === "found" && yk.hm.to.f === index; anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: yk.tapFound(index) } } } }
    Text { anchors.left: fRow.right; anchors.leftMargin: 14; anchors.verticalCenter: fRow.verticalCenter; width: 858 - fRow.width - 30
           text: root.t("Build each suit up from Ace to King"); wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(26); color: "#666" }
    // seven tableau columns
    Item { id: tabl; anchors.top: fRow.bottom; anchors.topMargin: 26; width: 858; height: 640
        Repeater { model: 7
            Item { id: colBox; readonly property int c: index; x: 8 + index * 121; width: 110; height: tabl.height
                Rectangle { width: 110; height: 155; radius: 10; color: "transparent"; border.color: yk.hmEmpty(colBox.c) ? root.accent : "#ddd"; border.width: yk.hmEmpty(colBox.c) ? 5 : 2 }
                MouseArea { anchors.fill: parent; onClicked: yk.tapCol(colBox.c, -1) }
                Repeater { model: yk.tab[colBox.c] || []
                    Card { y: yk.yOf(colBox.c, index); rank: modelData.r; suit: modelData.s; up: modelData.up; s: 0.92
                           picked: yk.sel !== null && yk.sel.col === colBox.c && index >= yk.sel.idx
                           Rectangle { visible: yk.hmCard(colBox.c, index); anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                           MouseArea { anchors.fill: parent; onClicked: yk.tapCol(colBox.c, index) } } } } } }
    Caps { anchors.bottom: btns.top; anchors.bottomMargin: 12; width: 858; horizontalAlignment: Text.AlignHCenter; text: (yk.hmText || yk.hint || (yk.stuck ? root.t("No moves left that get you anywhere. Undo or deal again.") : "")).toUpperCase(); color: root.accent; font.pixelSize: root.fs(18) }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        NewBtn { width: 274; caption: root.t("New deal"); filledWhen: yk.isWon() || yk.stuck; busy: yk.moves > 0 && !yk.isWon(); onConfirmed: yk.newGame() }
        Btn { width: 274; label: root.t("Undo"); dim: !yk.undoStack.length; onClicked: yk.undo() }
        Btn { visible: yk.hintOn; width: 274; label: root.t("Hint"); onClicked: yk.showHint() } }
}

import QtQuick
import "Cards.js" as C
import "BakersDozen.js" as BD
import "Stuck.js" as ST
Item {
    id: bd
    property var tab: []
    property var found: [[], [], [], []]
    property int sel: -1                     // selected pile (its top card moves)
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
    Timer { id: hmT; interval: 8000; onTriggered: bd.clearHm() }
    function clearHm() { hm = null; hmText = "" }
    onSelChanged: clearHm()
    function showHint() {
        if (isWon()) return
        var h = ST.hint("bakersDozen", { tab: tab, found: found }, {})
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
        onTriggered: bd.stuck = !(bd.isWon()) && ST.bakersDozen({ tab: bd.tab, found: bd.found }).stuck }
    function st() { return { tab: tab, found: found } }
    function isWon() { return BD.won(st()) }
    function fTop(f) { var p = found[f]; return p.length ? p[p.length - 1] : null }
    function save() { clearHm(); stuck = false; stuckT.restart(); sys.writeData("bakersdozen", JSON.stringify({ tab: tab, found: found, moves: moves, best: best, wins: wins, counted: counted })) }
    function newGame() { hints = 0; var g = BD.deal(C.deck(1)); tab = g.tab; found = g.found; sel = -1; undoStack = []; moves = 0; counted = false; save() }
    function say(t) { hint = t; hintT.restart() }
    function commit(g) {
        var u = undoStack.slice(); u.push(JSON.stringify({ tab: tab, found: found, moves: moves })); undoStack = u.slice(-80)
        tab = g.tab; found = g.found; sel = -1; moves++
        if (isWon() && !counted) { counted = true; wins++; if (!best || moves < best) best = moves }
        save()
    }
    function undo() {
        if (!undoStack.length) return
        var u = undoStack.slice(), o = JSON.parse(u.pop())
        tab = o.tab; found = o.found; moves = o.moves; undoStack = u; sel = -1; save()
    }
    function tapTab(c) {
        if (sel < 0) {
            if (tab[c].length) sel = c
            return
        }
        if (sel === c) {                     // tapped the selected pile again: try the foundation
            var r = null
            for (var f = 0; f < 4 && !r; f++) r = BD.move(st(), c, { kind: "found", f: f })
            if (r) commit(r); else sel = -1
            return
        }
        var n = BD.move(st(), sel, { kind: "tab", c: c })
        if (n) { commit(n); return }
        sel = -1
        if (tab[c].length) sel = c
        else say(root.t("Only a card one rank lower can go on a pile"))
    }
    function tapFound(f) {
        if (sel < 0) return
        var n = BD.move(st(), sel, { kind: "found", f: f })
        if (n) commit(n); else { say(root.t("Foundations build up by suit from Ace")); sel = -1 }
    }
    Timer { id: hintT; interval: 3500; onTriggered: bd.hint = "" }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("bakersdozen") || "null"); if (o && o.tab) { tab = o.tab; found = o.found; moves = o.moves; best = o.best || 0; wins = o.wins || 0; counted = !!o.counted } else newGame() } catch (e) { newGame() }
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    AppHeader { id: hd; title: root.t("Baker's Dozen"); note: bd.isWon() ? root.t("SOLVED IN %1", bd.moves) + bd.hintNote : bd.stuck ? root.t("NO MOVES LEFT") : root.t("%1 MOVES", bd.moves) }
    // foundations, one per suit
    Item { id: fRow; anchors.top: hd.bottom; anchors.topMargin: 12; width: 858; height: 100
        Repeater { model: 4
            Item { x: index * 80 + 4; width: 72; height: 100
                Rectangle { anchors.fill: parent; radius: 8; color: "transparent"; border.color: "#bbb"; border.width: 2 }
                Text { visible: bd.fTop(index) === null; anchors.centerIn: parent; text: ["♠", "♥", "♦", "♣"][index]
                       font.family: "Noto Sans"; font.pixelSize: 36; color: index === 1 || index === 2 ? "#e9b3b6" : "#ccc" }
                Card { visible: bd.fTop(index) !== null; rank: visible ? bd.fTop(index).r : 1; suit: index; s: 0.58 }
                Rectangle { visible: bd.hm !== null && bd.hm.to !== null && bd.hm.to.k === "found" && bd.hm.to.f === index; anchors.fill: parent; anchors.margins: -4; radius: 10; color: "transparent"; border.width: 5; border.color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: bd.tapFound(index) } } } }
    Text { x: 340; anchors.verticalCenter: fRow.verticalCenter; width: 500
           text: root.t("Foundations: Ace up to King") + (bd.best ? " · " + root.t("best %1", bd.best) : ""); font.family: root.serif; font.pixelSize: root.fs(26); color: "#666" }
    // thirteen piles of four
    Item { id: tabl; anchors.top: fRow.bottom; anchors.topMargin: 30; width: 858; height: 1000
        Repeater { model: 13
            Item { id: colBox; readonly property int c: index; x: index * 65; width: 70; height: tabl.height
                Rectangle { width: 70; height: 98; radius: 8; color: "transparent"; border.color: "#ddd"; border.width: 2 }
                Rectangle { anchors.fill: parent; color: "transparent"; border.color: bd.sel === colBox.c ? root.accent : "transparent"; border.width: 3; radius: 8 }
                MouseArea { anchors.fill: parent; onClicked: bd.tapTab(colBox.c) }
                Repeater { model: bd.tab[colBox.c] || []
                    Card { y: index * (bd.tab[colBox.c].length > 9 ? 18 : 28); rank: modelData.r; suit: modelData.s; s: 0.58
                           picked: bd.sel === colBox.c && index === bd.tab[colBox.c].length - 1
                           Rectangle { visible: bd.hmCard(colBox.c, index); anchors.fill: parent; anchors.margins: -4; radius: 8; color: "transparent"; border.width: 5; border.color: root.accent } } } } } }
    Caps { anchors.bottom: btns.top; anchors.bottomMargin: 12; width: 858; horizontalAlignment: Text.AlignHCenter; text: (bd.hmText || bd.hint || (bd.stuck ? root.t("No moves left that get you anywhere. Undo or deal again.") : "")).toUpperCase(); color: root.accent; font.pixelSize: root.fs(18) }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        NewBtn { width: 274; caption: root.t("New deal"); filledWhen: bd.isWon() || bd.stuck; busy: bd.moves > 0 && !bd.isWon(); onConfirmed: bd.newGame() }
        Btn { width: 274; label: root.t("Undo"); dim: !bd.undoStack.length; onClicked: bd.undo() }
        Btn { visible: bd.hintOn; width: 274; label: root.t("Hint"); onClicked: bd.showHint() } }
}

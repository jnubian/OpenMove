import QtQuick
import "Cards.js" as C
import "Stuck.js" as ST
Item {
    id: so
    property var stock: []
    property var waste: []
    property var found: [[], [], [], []]
    property var tab: [[], [], [], [], [], [], []]
    property var sel: null                   // { src: "waste"|"tab"|"found", col, idx }
    property var undoStack: []
    property int moves: 0
    property bool anyToEmpty: true           // relaxed rule: any card/stack may fill an empty column
    property string hint: ""
    property var hm: null                    // hinted move (see Stuck.js hint()), marked on the board
    property string hmText: ""
    property int hints: 0
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    Timer { id: hmT; interval: 8000; onTriggered: so.clearHm() }
    function clearHm() { hm = null; hmText = "" }
    onSelChanged: clearHm()
    // hint texts from Stuck.js (klondike):
    // t: "Deal a new row from the stock"
    // t: "Turn over the stock: then the %1 can be played"
    // t: "Draw from the stock"
    // t: "No hint: no clear next step. Try Undo or a different order."
    // t: "No moves left that get you anywhere. Undo or deal again."
    // t: "Move the %1 to the foundation"
    // t: "Move the %1 to the foundation and turn up a card"
    // t: "Move the %1 onto the %2"
    // t: "Move the %1 onto the %2 and turn up a card"
    // t: "Move the %1 to an empty column"
    // t: "Move the %1 to an empty column and turn up a card"
    // t: "Move the %1 from the waste to the foundation"
    // t: "Move the %1 from the waste to the foundation and turn up a card"
    // t: "Move the %1 from the waste onto the %2"
    // t: "Move the %1 from the waste onto the %2 and turn up a card"
    // t: "Move the %1 from the waste to an empty column"
    // t: "Move the %1 from the waste to an empty column and turn up a card"
    function showHint() {
        if (won) return
        var h = ST.hint("klondike", { stock: stock, waste: waste, tab: tab, found: found }, { draw: root.setting("games.klondikeDraw", 1) === 3 ? 3 : 1, anyToEmpty: anyToEmpty })
        if (h.mv && !hmText) hints++
        hm = h.mv; hmText = root.t(h.text); hmT.restart()
    }
    readonly property bool won: found.every(function(f) { return f.length === 13 })
    readonly property real cw: 122
    // stuck: no sequence of moves gets anywhere (bounded search in Stuck.js, run once after each change)
    property bool stuck: false
    property bool pickDeck: false
    Timer { id: stuckT; interval: 60; running: true
        onTriggered: so.stuck = !so.won && ST.klondike({ stock: so.stock, waste: so.waste, tab: so.tab, found: so.found }, { draw: root.setting("games.klondikeDraw", 1) === 3 ? 3 : 1, anyToEmpty: so.anyToEmpty }).stuck }
    function red(c) { return c.s === 1 || c.s === 2 }
    function snapshot() { var u = undoStack.slice(); u.push(JSON.stringify({ stock: stock, waste: waste, found: found, tab: tab, moves: moves })); undoStack = u.slice(-60) }
    function restore(j) { var o = JSON.parse(j); stock = o.stock; waste = o.waste; found = o.found; tab = o.tab; moves = o.moves; sel = null }
    function save() { clearHm(); stuck = false; stuckT.restart(); sys.writeData("solitaire", JSON.stringify({ stock: stock, waste: waste, found: found, tab: tab, moves: moves, anyToEmpty: anyToEmpty })) }
    Timer { id: hintTimer; interval: 4000; onTriggered: so.hint = "" }
    function newGame() {
        var d = C.deck(1), t = [[], [], [], [], [], [], []]
        for (var c = 0; c < 7; c++) for (var k = 0; k <= c; k++) { var card = d.pop(); card.up = k === c; t[c].push(card) }
        tab = t; stock = d.map(function(x) { x.up = false; return x }); waste = []; found = [[], [], [], []]; sel = null; moves = 0; undoStack = []; hints = 0; save()
    }
    function clone(a) { return JSON.parse(JSON.stringify(a)) }
    function picked() {                      // cards being moved
        if (!sel) return []
        if (sel.src === "waste") return waste.slice(-1)
        if (sel.src === "found") return found[sel.col].slice(-1)
        return tab[sel.col].slice(sel.idx)
    }
    function canFound(card, f) { var top = found[f][found[f].length - 1]; return top ? (top.s === card.s && card.r === top.r + 1) : (card.r === 1 && f === card.s) }
    function canTab(card, c) { var top = tab[c][tab[c].length - 1]; return top ? (top.up && red(top) !== red(card) && top.r === card.r + 1) : (anyToEmpty || card.r === 13) }
    function removeSel() {
        if (sel.src === "waste") { var w = waste.slice(); w.pop(); waste = w }
        else if (sel.src === "found") { var f = clone(found); f[sel.col].pop(); found = f }
        else { var t = clone(tab); t[sel.col] = t[sel.col].slice(0, sel.idx); var col = t[sel.col]; if (col.length) col[col.length - 1].up = true; tab = t }
    }
    property bool autoSnapped: false
    function snapMove() { if (inAuto) { if (autoSnapped) return; autoSnapped = true } snapshot() }
    function moveTo(kind, col) {
        var cards = picked(); if (!cards.length) return false
        if (kind === "found") { if (cards.length !== 1 || !canFound(cards[0], col)) return false
            snapMove(); removeSel(); var f = clone(found); f[col].push(cards[0]); found = f }
        else { if (sel.src === "tab" && sel.col === col) return false
            if (!canTab(cards[0], col)) {
                var top = tab[col][tab[col].length - 1]
                hint = !top ? root.t("Only a King can go in an empty column (switch Rule to allow any)")
                     : red(top) ? root.t("Needs a black %1 on that column", ["", "", "", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q"][top.r])
                     : root.t("Needs a red %1 on that column", ["", "", "", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q"][top.r])
                hintTimer.restart(); return false }
            snapMove(); removeSel(); var t = clone(tab); t[col] = t[col].concat(cards); tab = t }
        moves++; sel = null
        if (!inAuto) save()
        if (!inAuto && root.setting("games.autoHome", false) === true) autoAll()
        return true
    }
    function autoFound() {                   // send this selection home if it fits
        var cards = picked(); if (cards.length !== 1) return false
        return moveTo("found", cards[0].s)
    }
    function tapStock() {
        if (!stock.length && !waste.length) { sel = null; return }
        snapshot(); sel = null
        if (stock.length) { var s = stock.slice(), w = waste.slice(), n = root.setting("games.klondikeDraw", 1) === 3 ? 3 : 1
            while (n-- > 0 && s.length) { var c = s.pop(); c.up = true; w.push(c) }
            stock = s; waste = w }
        else { stock = waste.slice().reverse().map(function(x) { x.up = false; return x }); waste = [] }
        moves++; save()
    }
    function tapTab(c, i) {
        if (sel) {
            if (sel.src === "tab" && sel.col === c && sel.idx === i) { if (!autoFound()) sel = null; return }
            if (moveTo("tab", c)) return
        }
        if (i >= 0 && tab[c][i].up) sel = { src: "tab", col: c, idx: i }; else sel = null
    }
    property bool inAuto: false
    function autoAll() {
        inAuto = true; autoSnapped = false
        var again = true
        while (again) { again = false
            for (var c = 0; c < 7 && !again; c++) if (tab[c].length) { sel = { src: "tab", col: c, idx: tab[c].length - 1 }; if (autoFound()) again = true }
            if (!again && waste.length) { sel = { src: "waste" }; if (autoFound()) again = true } }
        sel = null; inAuto = false
        if (autoSnapped) save()
    }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("solitaire") || "null"); if (o && o.tab) { stock = o.stock; waste = o.waste; found = o.found; tab = o.tab; moves = o.moves; if (o.anyToEmpty !== undefined) anyToEmpty = o.anyToEmpty } else newGame() } catch (e) { newGame() }
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    AppHeader { id: hd; title: root.t("Solitaire"); note: so.won ? root.t("SOLVED IN %1", so.moves) + (so.hints > 0 ? " · " + (so.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", so.hints)) : "") : so.stuck ? root.t("NO MOVES LEFT") : root.t("%1 MOVES", so.moves) }
    Item {
        id: top; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: 172
        // stock
        Item { x: 0; width: 114; height: 160
            Rectangle { anchors.fill: parent; radius: 12; color: "transparent"; border.color: "#bbb"; border.width: 3
                Text { anchors.centerIn: parent; text: "↻"; font.family: "Noto Sans"; font.pixelSize: 60; color: "#bbb" } }
            Card { visible: so.stock.length > 0; up: false; s: 0.95 }
            Rectangle { visible: so.hm !== null && so.hm.from.k === "stock"; anchors.fill: parent; anchors.margins: -5; radius: 14; color: "transparent"; border.width: 5; border.color: root.accent }
            MouseArea { anchors.fill: parent; onClicked: so.tapStock() } }
        // deck (card back) picker
        Btn { x: so.cw * 2 + 6; y: 50; width: 112; height: 60; size: 22; label: root.t("Deck"); onClicked: so.pickDeck = !so.pickDeck }
        // waste
        Item { x: so.cw; width: 114; height: 160
            Card { visible: so.waste.length > 0; readonly property var c: so.waste[so.waste.length - 1]; rank: c ? c.r : 1; suit: c ? c.s : 0; s: 0.95
                   picked: so.sel !== null && so.sel.src === "waste" }
            Rectangle { visible: so.hm !== null && so.hm.from.k === "waste"; anchors.fill: parent; anchors.margins: -5; radius: 14; color: "transparent"; border.width: 5; border.color: root.accent }
            MouseArea { anchors.fill: parent; onClicked: { if (!so.waste.length) return; if (so.sel && so.sel.src === "waste") { if (!so.autoFound()) so.sel = null } else so.sel = { src: "waste" } } } }
        // foundations
        Repeater { model: 4
            Item { x: (3 + index) * so.cw; width: 114; height: 160
                Rectangle { anchors.fill: parent; radius: 12; color: "transparent"; border.color: "#bbb"; border.width: 3
                    Text { anchors.centerIn: parent; text: ["♠", "♥", "♦", "♣"][index]; font.family: "Noto Sans"; font.pixelSize: 64; color: "#ccc" } }
                Card { visible: so.found[index].length > 0; readonly property var c: so.found[index][so.found[index].length - 1]; rank: c ? c.r : 1; suit: c ? c.s : 0; s: 0.95
                       picked: so.sel !== null && so.sel.src === "found" && so.sel.col === index }
                Rectangle { visible: so.hm !== null && ((so.hm.to && so.hm.to.k === "found" && so.hm.to.f === index) || (so.hm.from.k === "found" && so.hm.from.f === index)); anchors.fill: parent; anchors.margins: -5; radius: 14; color: "transparent"; border.width: 5; border.color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: { if (so.sel && so.moveTo("found", index)) return
                                                               if (so.found[index].length) so.sel = { src: "found", col: index }; else so.sel = null } } } }
    }
    Item {
        id: tableau; anchors.top: top.bottom; anchors.topMargin: 18; width: 858; height: 1180
        Repeater { model: 7
            Item {
                readonly property int c: index
                readonly property var col: so.tab[index]
                readonly property real step: col.length > 14 ? 40 : 52
                x: index * so.cw; width: 114; height: parent.height
                Rectangle { width: 114; height: 160; radius: 12; color: "transparent"; border.width: so.hm !== null && !parent.col.length && so.hm.to && so.hm.to.k === "tab" && so.hm.to.c === parent.c ? 5 : 3
                            border.color: so.hm !== null && !parent.col.length && so.hm.to && so.hm.to.k === "tab" && so.hm.to.c === parent.c ? root.accent : "#ddd" }
                MouseArea { anchors.fill: parent; onClicked: so.tapTab(parent.c, -1) }
                Repeater { model: parent.col
                    Card { readonly property real yy: { var y = 0; for (var k = 0; k < index; k++) y += parent.col[k].up ? parent.step : 26; return y }
                           y: yy; rank: modelData.r; suit: modelData.s; up: modelData.up; s: 0.95
                           picked: so.sel !== null && so.sel.src === "tab" && so.sel.col === parent.c && index >= so.sel.idx
                           Rectangle { visible: so.hm !== null && ((so.hm.from.k === "tab" && so.hm.from.c === parent.parent.c && index >= so.hm.from.i) || (so.hm.to && so.hm.to.k === "tab" && so.hm.to.c === parent.parent.c && index === parent.parent.col.length - 1))
                                       anchors.fill: parent; anchors.margins: -5; radius: 14; color: "transparent"; border.width: 5; border.color: root.accent }
                           MouseArea { anchors.fill: parent; onClicked: so.tapTab(parent.parent.c, index) } } }
            }
        }
    }
    Caps { anchors.bottom: btnRow.top; anchors.bottomMargin: 16; width: 858; horizontalAlignment: Text.AlignHCenter; text: (so.hmText || so.hint || (so.stuck ? root.t("No moves left that get you anywhere. Undo or deal again.") : "")).toUpperCase(); color: root.accent; font.pixelSize: root.fs(18) }
    Row { id: btnRow; anchors.bottom: parent.bottom; spacing: so.hintOn ? 12 : 18
        NewBtn { width: so.hintOn ? 162 : 201; size: so.hintOn ? 24 : 28; caption: root.t("New deal"); filledWhen: so.won || so.stuck; busy: so.moves > 0 && !so.won; onConfirmed: { var keep = so.anyToEmpty; so.newGame(); so.anyToEmpty = keep; so.save() } }
        Btn { width: so.hintOn ? 162 : 201; size: so.hintOn ? 24 : 28; label: so.anyToEmpty ? root.t("Rule: any") : root.t("Rule: Kings"); onClicked: { so.anyToEmpty = !so.anyToEmpty; so.save() } }
        Btn { width: so.hintOn ? 162 : 201; size: so.hintOn ? 24 : 28; label: root.t("Undo"); dim: !so.undoStack.length; onClicked: if (so.undoStack.length) { var u = so.undoStack.slice(); so.restore(u.pop()); so.undoStack = u; so.save() } }
        Btn { width: so.hintOn ? 162 : 201; size: so.hintOn ? 24 : 28; label: root.t("Auto home"); onClicked: so.autoAll() }
        Btn { visible: so.hintOn; width: 162; size: 24; label: root.t("Hint"); onClicked: so.showHint() } }
    // deck picker: tap a back to use it for every card game
    Rectangle { visible: so.pickDeck; anchors.top: top.bottom; anchors.topMargin: 4; x: 0; width: 858; height: 222; z: 5; radius: 14; color: "white"; border.width: 3; border.color: "black"
        Caps { x: 20; y: 12; text: root.t("Card back").toUpperCase(); font.pixelSize: root.fs(18) }
        Row { anchors.horizontalCenter: parent.horizontalCenter; y: 44; spacing: 14
            Repeater { model: ["dots", "lattice", "stripes", "noir", "linen", "checks"]
                Card { up: false; backId: modelData; s: 1; picked: modelData === c0.back
                    MouseArea { anchors.fill: parent; onClicked: { root.setSetting("cards.back", modelData); so.pickDeck = false } } } } } }
    Card { id: c0; visible: false; up: false }
}

import QtQuick
import "GameHints.js" as GH
Item {
    id: rv
    property var b: []                   // 64: 0 empty, 1 you (black), 2 tablet (white)
    property int turn: 1
    property bool over: false
    property bool thinking: false
    // Face to face: two people at one tablet, black and white take turns. Black sits at the bottom,
    // white at the top, and the top band is turned 180 degrees for white. No tablet player, no hints.
    property bool ftf: false
    property int passed: 0               // face to face: 1 or 2 = that side had no move and passed
    readonly property var wts: [100, -20, 10, 5, 5, 10, -20, 100, -20, -50, -2, -2, -2, -2, -50, -20, 10, -2, 1, 1, 1, 1, -2, 10, 5, -2, 1, 0, 0, 1, -2, 5,
                              5, -2, 1, 0, 0, 1, -2, 5, 10, -2, 1, 1, 1, 1, -2, 10, -20, -50, -2, -2, -2, -2, -50, -20, 100, -20, 10, 5, 5, 10, -20, 100]
    function reset() { var z = []; for (var i = 0; i < 64; i++) z.push(0); z[27] = z[36] = 2; z[28] = z[35] = 1; b = z; turn = 1; over = false; hints = 0; passed = 0; ai.stop(); thinking = false; clearHint() }
    function toggleFtf() { ftf = !ftf; reset() }
    function flips(g, i, p) {
        if (g[i]) return []
        var out = [], r = Math.floor(i / 8), c = i % 8, o = 3 - p
        for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) { if (!dr && !dc) continue
            var line = [], rr = r + dr, cc = c + dc
            while (rr >= 0 && rr < 8 && cc >= 0 && cc < 8 && g[rr * 8 + cc] === o) { line.push(rr * 8 + cc); rr += dr; cc += dc }
            if (line.length && rr >= 0 && rr < 8 && cc >= 0 && cc < 8 && g[rr * 8 + cc] === p) out = out.concat(line) }
        return out
    }
    function moves(g, p) { var m = []; for (var i = 0; i < 64; i++) if (flips(g, i, p).length) m.push(i); return m }
    function apply(g, i, p) { var n = g.slice(), f = flips(g, i, p); n[i] = p; f.forEach(function(k) { n[k] = p }); return n }
    function count(p) { return b.filter(function(v) { return v === p }).length }
    function score(g) { var s = 0; for (var i = 0; i < 64; i++) s += g[i] === 2 ? wts[i] : g[i] === 1 ? -wts[i] : 0; return s + 4 * (moves(g, 2).length - moves(g, 1).length) }
    function mini(g, d, a, be, p) {
        var ms = moves(g, p); if (d === 0 || (!ms.length && !moves(g, 3 - p).length)) return score(g)
        if (!ms.length) return mini(g, d - 1, a, be, 3 - p)
        for (var k = 0; k < ms.length; k++) { var v = mini(apply(g, ms[k], p), d - 1, a, be, 3 - p)
            if (p === 2) a = Math.max(a, v); else be = Math.min(be, v); if (a >= be) break }
        return p === 2 ? a : be
    }
    function after() {
        if (moves(b, turn).length) { if (turn === 2) { thinking = true; ai.start() } return }
        turn = 3 - turn
        if (!moves(b, turn).length) { over = true; return }
        if (turn === 2) { thinking = true; ai.start() }
    }
    function tap(i) {
        if (ftf) {
            if (over || thinking || !flips(b, i, turn).length) return
            var me = turn
            b = apply(b, i, me); turn = 3 - me; passed = 0
            if (!moves(b, turn).length) { if (moves(b, me).length) { turn = me; passed = 3 - me } else over = true }
            return
        }
        if (over || turn !== 1 || thinking || !flips(b, i, 1).length) return; b = apply(b, i, 1); turn = 2; after()
    }
    Timer { id: ai; interval: 400; onTriggered: {
        var ms = rv.moves(rv.b, 2), best = ms[0], bv = -1e9
        for (var k = 0; k < ms.length; k++) { var v = rv.mini(rv.apply(rv.b, ms[k], 2), 3, -1e9, 1e9, 1) + Math.random(); if (v > bv) { bv = v; best = ms[k] } }
        rv.thinking = false; if (best !== undefined) rv.b = rv.apply(rv.b, best, 2); rv.turn = 1; rv.after() } }
    Component.onCompleted: { reset(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }       // screenshot hook
    readonly property var legalNow: !thinking && !over && (ftf || turn === 1) ? moves(b, turn) : []
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property int hintCell: -1
    property string hintText: ""
    function clearHint() { hintCell = -1; hintText = ""; hintT.stop() }
    function showHint() {
        if (over || turn !== 1 || thinking || ftf) return
        var h = GH.rvHint(b); if (!h) return
        if (hintCell < 0) hints++
        hintCell = h.cell; hintText = root.t("Hint: %1", root.t(h.why)); hintT.restart()
    }
    // GameHints.js rvHint() reasons:  // t: "Takes a corner"
    // t: "Flips %1 disc and keeps your position safe"  // t: "Flips %1 discs and keeps your position safe"
    Timer { id: hintT; interval: 8000; onTriggered: rv.clearHint() }
    onBChanged: clearHint()
    AppHeader { id: hd; title: root.t("Reversi"); note: rv.ftf ? root.t("FACE TO FACE") : rv.hints > 0 && rv.over && rv.count(1) > rv.count(2) ? (rv.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", rv.hints)) : "" }
    Item {
        id: topBand; visible: rv.ftf; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: 110
        rotation: 180; transformOrigin: Item.Center
        Column { anchors.centerIn: parent; spacing: 4
            Serif { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(64); font.weight: Font.DemiBold; text: rv.count(2) }
            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: rv.turn === 2 && !rv.over ? root.t("WHITE · your move, tap a square") : rv.over ? root.t("WHITE") : root.t("WHITE · waiting for black")
                   color: rv.turn === 2 && !rv.over ? root.accent : "#777" } }
    }
    Row { id: sc; anchors.top: hd.bottom; anchors.topMargin: 10; spacing: 0; visible: !rv.ftf
        Repeater { model: [[root.t("YOU · BLACK"), 1], [root.t("TABLET · WHITE"), 2]]
            Column { width: 429
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; color: rv.turn === modelData[1] && !rv.over ? root.accent : "#777" }
                Serif { anchors.horizontalCenter: parent.horizontalCenter; text: rv.count(modelData[1]); font.pixelSize: root.fs(72); font.weight: Font.DemiBold } } } }
    Rectangle {
        id: board; anchors.top: sc.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; width: 858; height: 858; color: "#1f5c32"
        Grid { x: 5; y: 5; columns: 8; spacing: 4
            Repeater { model: 64
                Rectangle { width: 102; height: 102; color: "#3f8a55"
                    readonly property int v: rv.b[index] || 0
                    Rectangle { visible: parent.v !== 0; anchors.centerIn: parent; width: 84; height: 84; radius: 42; color: parent.v === 1 ? "black" : "white"; border.width: 3 }
                    Rectangle { visible: rv.legalNow.indexOf(index) >= 0 && rv.hintCell !== index; anchors.centerIn: parent; width: 22; height: 22; radius: 11; color: "#f2c200" }
                    Rectangle { visible: rv.hintCell === index; anchors.centerIn: parent; width: 90; height: 90; radius: 45; color: "#f2c200"; border.width: 8; border.color: root.accent }
                    MouseArea { anchors.fill: parent; onClicked: rv.tap(index) } } } }
    }
    Serif { anchors.top: board.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(rv.ftf ? 46 : rv.hintText && !rv.over && !rv.thinking ? 38 : 54); font.weight: Font.DemiBold
            text: rv.ftf ? (rv.over ? (rv.count(1) > rv.count(2) ? root.t("Black wins!") : rv.count(1) < rv.count(2) ? root.t("White wins!") : root.t("Draw"))
                            : (rv.turn === 1 ? root.t("Black %1 · your move, tap a square", rv.count(1)) : root.t("Black %1 · waiting for white", rv.count(1)))
                              + (rv.passed ? (rv.passed === 1 ? root.t(" · black had no move") : root.t(" · white had no move")) : ""))
            : rv.over ? (rv.count(1) > rv.count(2) ? root.t("You win!") : rv.count(1) < rv.count(2) ? root.t("Tablet wins") : root.t("Draw")) : rv.thinking ? root.t("Thinking…") : rv.hintText || root.t("Your move") }
    Row { anchors.bottom: parent.bottom; spacing: 14
        Btn { width: 200; size: 26; label: root.t("New game"); filled: rv.over; onClicked: rv.reset() }
        Btn { width: 200; size: 26; visible: rv.hintOn && !rv.ftf; label: root.t("Hint"); dim: rv.over || rv.turn !== 1 || rv.thinking; onClicked: rv.showHint() }
        Btn { width: 200; size: 26; label: rv.ftf ? root.t("Vs tablet") : root.t("Face to face"); onClicked: rv.toggleFtf() } }
}

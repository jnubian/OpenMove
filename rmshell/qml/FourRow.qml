import QtQuick
import "GameHints.js" as GH
Item {
    id: fr
    readonly property int nc: 7
    readonly property int nr: 6
    property var g: []                   // nr*nc, 0 empty 1 you 2 tablet
    property int winner: 0               // 1, 2, 3 = draw
    property var line: []
    property var score: [0, 0, 0]
    property int depth: 5
    property bool thinking: false
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property int hintCol: -1
    property string hintText: ""
    // Face to face: two people at one tablet. Yellow sits at the bottom, red at the top, and the top
    // band is turned 180 degrees so red can read it. No tablet player, no hints.
    property bool ftf: false
    property int toMove: 1               // face to face only: 1 yellow, 2 red
    function clearHint() { hintCol = -1; hintText = ""; hintT.stop() }
    function showHint() {
        if (winner || thinking || ftf) return
        var h = GH.c4Hint(g, 5); if (!h) return
        if (hintCol < 0) hints++
        hintCol = h.col; hintText = root.t("Hint: %1", root.t(h.why))
        // t: "Wins with four in a row"
        // t: "Blocks four in a row"
        // t: "Sets up a forced win"
        // t: "The middle column gives the most options"
        // t: "The best column after looking ahead"
        hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: fr.clearHint() }
    function reset() { var z = []; for (var i = 0; i < nr * nc; i++) z.push(0); g = z; winner = 0; line = []; hints = 0; toMove = 1; ai.stop(); thinking = false; clearHint() }
    function toggleFtf() { ftf = !ftf; reset() }
    function drop(b, c, p) { for (var r = nr - 1; r >= 0; r--) if (!b[r * nc + c]) { b[r * nc + c] = p; return r } return -1 }
    function check(b) {
        var dirs = [[0, 1], [1, 0], [1, 1], [1, -1]]
        for (var r = 0; r < nr; r++) for (var c = 0; c < nc; c++) { var p = b[r * nc + c]; if (!p) continue
            for (var d = 0; d < 4; d++) { var cells = [r * nc + c], ok = true
                for (var k = 1; k < 4; k++) { var rr = r + dirs[d][0] * k, cc = c + dirs[d][1] * k
                    if (rr < 0 || rr >= nr || cc < 0 || cc >= nc || b[rr * nc + cc] !== p) { ok = false; break } cells.push(rr * nc + cc) }
                if (ok) return { p: p, cells: cells } } }
        return b.indexOf(0) < 0 ? { p: 3, cells: [] } : null
    }
    function heur(b) {                   // windows of four, from the tablet's view
        var s = 0, dirs = [[0, 1], [1, 0], [1, 1], [1, -1]]
        for (var r = 0; r < nr; r++) for (var c = 0; c < nc; c++) for (var d = 0; d < 4; d++) {
            var me = 0, op = 0, ok = true
            for (var k = 0; k < 4; k++) { var rr = r + dirs[d][0] * k, cc = c + dirs[d][1] * k
                if (rr < 0 || rr >= nr || cc < 0 || cc >= nc) { ok = false; break } var v = b[rr * nc + cc]; if (v === 2) me++; else if (v === 1) op++ }
            if (!ok || (me && op)) continue
            s += [0, 1, 6, 40][me] || 0; s -= [0, 1, 7, 60][op] || 0
        }
        for (var r2 = 0; r2 < nr; r2++) s += b[r2 * nc + 3] === 2 ? 3 : b[r2 * nc + 3] === 1 ? -3 : 0
        return s
    }
    function search(b, d, a, be, max) {
        var w = check(b); if (w) return w.p === 2 ? 100000 + d : w.p === 1 ? -100000 - d : 0
        if (d === 0) return heur(b)
        var order = [3, 2, 4, 1, 5, 0, 6]
        for (var i = 0; i < 7; i++) { var c = order[i]; if (b[c]) continue
            var r = drop(b, c, max ? 2 : 1), v = search(b, d - 1, a, be, !max); b[r * nc + c] = 0
            if (max) { if (v > a) a = v } else { if (v < be) be = v }
            if (a >= be) break }
        return max ? a : be
    }
    function finish(w) { winner = w.p; line = w.cells; var s = score.slice(); s[w.p === 1 ? 0 : w.p === 2 ? 2 : 1]++; score = s }
    function play(c) {
        if (winner || thinking || g[c]) return
        clearHint()
        if (ftf) {
            var fb = g.slice(); drop(fb, c, toMove); g = fb
            var fw = check(fb); if (fw) { finish(fw); return }
            toMove = 3 - toMove; return
        }
        var b = g.slice(); drop(b, c, 1); g = b
        var w = check(b); if (w) { finish(w); return }
        thinking = true; ai.start()
    }
    Timer { id: ai; interval: 80; onTriggered: {
        var b = fr.g.slice(), best = -1, bv = -1e9, order = [3, 2, 4, 1, 5, 0, 6]
        for (var i = 0; i < 7; i++) { var c = order[i]; if (b[c]) continue; var r = fr.drop(b, c, 2); var v = fr.search(b, fr.depth, -1e9, 1e9, false) + Math.random(); b[r * fr.nc + c] = 0
            if (v > bv) { bv = v; best = c } }
        fr.drop(b, best, 2); fr.g = b; fr.thinking = false
        var w = fr.check(b); if (w) fr.finish(w) } }
    Component.onCompleted: { reset(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }       // screenshot hook
    AppHeader { id: hd; title: root.t("Four in a Row"); note: fr.ftf ? root.t("FACE TO FACE") : fr.hints > 0 && fr.winner === 1 ? (fr.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", fr.hints)) : "" }
    // Face to face: the top band is turned round for the player at the top of the tablet.
    Item {
        id: topBand; visible: fr.ftf; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: 96
        rotation: 180; transformOrigin: Item.Center
        Serif { anchors.centerIn: parent; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                font.pixelSize: root.fs(38); font.weight: Font.DemiBold; color: root.accent
                text: fr.winner === 2 ? root.t("Red %1 · you win!", fr.score[2]) : fr.winner === 1 ? root.t("Red %1 · yellow wins", fr.score[2]) : fr.winner === 3 ? root.t("Red %1 · draw", fr.score[2]) : fr.toMove === 2 ? root.t("Red %1 · your move, tap a column", fr.score[2]) : root.t("Red %1 · waiting for yellow", fr.score[2]) }
    }
    Row { id: sc; anchors.top: hd.bottom; anchors.topMargin: 10; visible: !fr.ftf
        Repeater { model: [[root.t("YOU"), 0, "#c99a00"], [root.t("DRAWS"), 1, "#777"], [root.t("TABLET"), 2, root.accent]]
            Column { width: 286
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; color: modelData[2] }
                Serif { anchors.horizontalCenter: parent.horizontalCenter; text: fr.score[modelData[1]]; font.pixelSize: root.fs(64); font.weight: Font.DemiBold } } } }
    Rectangle {
        id: boardBox; anchors.top: sc.bottom; anchors.topMargin: 20; width: 858; height: 736; radius: 24; color: "#1f4f99"
        Grid { anchors.centerIn: parent; columns: 7; spacing: 10
            Repeater { model: fr.nr * fr.nc
                Rectangle { width: 108; height: 108; radius: 54
                    readonly property int v: fr.g[index] || 0
                    color: v === 1 ? "#f2c200" : v === 2 ? root.accent : "#e8eef8"
                    border.width: fr.line.indexOf(index) >= 0 ? 10 : 0; border.color: "#178a3c"
                     } } }
        Rectangle { visible: fr.hintCol >= 0; x: 15 + fr.hintCol * 118 - 4; y: 10; width: 116; height: parent.height - 20; radius: 20; color: "transparent"; border.width: 8; border.color: "white" }
        MouseArea { anchors.fill: parent; onClicked: fr.play(Math.min(6, Math.max(0, Math.floor((mouse.x - 15) / 118)))) }
    }
    Serif { anchors.top: boardBox.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(fr.hintText && !fr.winner && !fr.thinking ? 38 : 54); font.weight: Font.DemiBold
            text: fr.ftf ? (fr.winner === 1 ? root.t("Yellow %1 · yellow wins!", fr.score[0]) : fr.winner === 2 ? root.t("Yellow %1 · red wins!", fr.score[0]) : fr.winner === 3 ? root.t("Yellow %1 · draw", fr.score[0])
                             : fr.toMove === 1 ? root.t("Yellow %1 · your move, tap a column", fr.score[0]) : root.t("Yellow %1 · waiting for red", fr.score[0]))
                          : fr.winner === 1 ? root.t("You win!") : fr.winner === 2 ? root.t("Tablet wins") : fr.winner === 3 ? root.t("Draw") : fr.thinking ? root.t("Thinking…") : fr.hintText || root.t("Tap a column — you're yellow") }
    Row { anchors.bottom: parent.bottom; spacing: 14
        Btn { width: 200; size: 26; visible: !fr.ftf; label: [root.t("Easy"), root.t("Medium"), root.t("Hard")][[2, 5, 6].indexOf(fr.depth)]; onClicked: fr.depth = fr.depth === 2 ? 5 : fr.depth === 5 ? 6 : 2 }
        Btn { width: 200; size: 26; visible: fr.hintOn && !fr.ftf; label: root.t("Hint"); dim: fr.winner !== 0 || fr.thinking; onClicked: fr.showHint() }
        Btn { width: 200; size: 26; label: root.t("New game"); filled: fr.winner !== 0; onClicked: fr.reset() }
        Btn { width: 200; size: 26; label: fr.ftf ? root.t("Vs tablet") : root.t("Face to face"); onClicked: fr.toggleFtf() } }
}

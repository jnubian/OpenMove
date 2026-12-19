import QtQuick
import "GameHints.js" as GH
Item {
    id: gm
    readonly property int n: 15
    property var g: []
    property int winner: 0
    property var line: []
    property int lastMove: -1
    property var score: [0, 0]
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property int hintCell: -1
    property string hintText: ""
    function clearHint() { hintCell = -1; hintText = ""; hintT.stop() }
    function showHint() {
        if (winner || ai.running) return
        var h = GH.gmHint(g); if (!h) return
        if (hintCell < 0) hints++
        hintCell = h.cell; hintText = root.t("Hint: %1", root.t(h.why)); hintT.restart()
        // t: "Start in the centre"
        // t: "Wins with five in a row"
        // t: "Blocks five in a row"
        // t: "Makes four in a row"
        // t: "Blocks four in a row"
        // t: "Builds an open three"
        // t: "Blocks three in a row"
        // t: "A strong point next to the stones"
    }
    Timer { id: hintT; interval: 8000; onTriggered: gm.clearHint() }
    function reset() { var z = []; for (var i = 0; i < n * n; i++) z.push(0); g = z; winner = 0; line = []; lastMove = -1; hints = 0; ai.stop(); clearHint() }
    function at(b, r, c) { return r < 0 || r >= n || c < 0 || c >= n ? -1 : b[r * n + c] }
    function five(b, i) {
        var p = b[i], r = Math.floor(i / n), c = i % n, dirs = [[0, 1], [1, 0], [1, 1], [1, -1]]
        for (var d = 0; d < 4; d++) { var cells = [i]
            for (var s = -1; s <= 1; s += 2) { var k = 1; while (at(b, r + dirs[d][0] * k * s, c + dirs[d][1] * k * s) === p) { cells.push((r + dirs[d][0] * k * s) * n + c + dirs[d][1] * k * s); k++ } }
            if (cells.length >= 5) return cells }
        return null
    }
    function lineScore(b, i, p) {             // how strong a stone of p at i would be
        var r = Math.floor(i / n), c = i % n, dirs = [[0, 1], [1, 0], [1, 1], [1, -1]], total = 0
        for (var d = 0; d < 4; d++) { var cnt = 1, open = 0
            for (var s = -1; s <= 1; s += 2) { var k = 1; while (at(b, r + dirs[d][0] * k * s, c + dirs[d][1] * k * s) === p) { cnt++; k++ }
                if (at(b, r + dirs[d][0] * k * s, c + dirs[d][1] * k * s) === 0) open++ }
            total += cnt >= 5 ? 1000000 : open === 0 ? 0 : [0, 1, 10, 100, 2000][cnt] * (open === 2 ? 10 : 1) }
        return total
    }
    function aiMove() {
        if (winner) return
        var best = -1, bv = -1
        for (var i = 0; i < n * n; i++) { if (g[i]) continue
            var r = Math.floor(i / n), c = i % n, near = false
            for (var dr = -2; dr <= 2 && !near; dr++) for (var dc = -2; dc <= 2; dc++) if (at(g, r + dr, c + dc) > 0) { near = true; break }
            if (!near) continue
            var v = lineScore(g, i, 2) * 1.1 + lineScore(g, i, 1) + Math.random()
            if (v > bv) { bv = v; best = i } }
        if (best < 0) best = Math.floor(n * n / 2)
        place(best, 2)
    }
    function place(i, p) { var b = g.slice(); b[i] = p; g = b; lastMove = i
        var w = five(b, i); if (w) { winner = p; line = w; var s = score.slice(); s[p - 1]++; score = s }
        else if (b.indexOf(0) < 0) winner = 3 }
    function tap(i) { if (winner || g[i] || ai.running) return; clearHint(); place(i, 1); if (!winner) ai.start() }
    Timer { id: ai; interval: 150; onTriggered: gm.aiMove() }
    Component.onCompleted: { reset(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }       // screenshot hook
    AppHeader { id: hd; title: root.t("Gomoku"); note: root.t("YOU %1 · TABLET %2", gm.score[0], gm.score[1]) + (gm.hints > 0 && gm.winner === 1 ? " · " + (gm.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", gm.hints)) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(30); color: "#777"; text: root.t("Five in a row wins · you are black") }
    Rectangle {
        id: board; anchors.top: sub.bottom; anchors.topMargin: 20; width: 858; height: 858; color: "#e8c98f"; radius: 8
        Repeater { model: gm.n; Rectangle { x: 28.6 + index * 57.2 - 1; y: 28.6; width: 2; height: 858 - 57.2; color: "#6b4f2a" } }
        Repeater { model: gm.n; Rectangle { y: 28.6 + index * 57.2 - 1; x: 28.6; height: 2; width: 858 - 57.2; color: "#6b4f2a" } }
        Repeater { model: gm.n * gm.n
            Item { x: (index % gm.n) * 57.2; y: Math.floor(index / gm.n) * 57.2; width: 57.2; height: 57.2
                readonly property int v: gm.g[index] || 0
                Rectangle { visible: parent.v > 0; anchors.centerIn: parent; width: 50; height: 50; radius: 25
                            color: parent.v === 1 ? "black" : "white"; border.width: gm.line.indexOf(index) >= 0 ? 6 : 2; border.color: gm.line.indexOf(index) >= 0 ? root.accent : "black" }
                Rectangle { visible: gm.hintCell === index; anchors.centerIn: parent; width: 56; height: 56; radius: 28; color: "transparent"; border.width: 7; border.color: root.accent }
                Rectangle { visible: gm.lastMove === index; anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: gm.tap(index) } } }
    }
    Serif { anchors.top: board.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(gm.hintText && !gm.winner ? 38 : 54); font.weight: Font.DemiBold
            color: gm.winner === 1 ? root.green : gm.winner === 2 ? root.accent : "black"
            text: gm.winner === 1 ? root.t("You win!") : gm.winner === 2 ? root.t("Tablet wins") : gm.winner === 3 ? root.t("Draw") : gm.hintText || root.t("Your move") }
    Row { anchors.bottom: parent.bottom; spacing: 18
        Btn { width: gm.hintOn ? 420 : 858; label: root.t("New game"); filled: gm.winner !== 0; onClicked: gm.reset() }
        Btn { width: 420; visible: gm.hintOn; label: root.t("Hint"); dim: gm.winner !== 0; onClicked: gm.showHint() } }
}

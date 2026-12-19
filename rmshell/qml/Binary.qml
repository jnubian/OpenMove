import QtQuick
import "HintsGrid.js" as HG
Item {
    id: bn
    property int n: 8
    property var sol: []
    property var given: []
    property var cells: []                    // -1 empty, 0, 1
    property bool solved: false
    property var bad: []
    property var hintCells: []
    property var hintRefs: []
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintCells = []; hintRefs = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        var h = HG.binary(bn.n, bn.cells, bn.sol, bn.given)
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintRefs = h.refs || []; hintText = h.text
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: bn.clearHint() }
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    onCellsChanged: clearHint()
    function valid(g, n, i) {                 // partial check around i
        var r = Math.floor(i / n), c = i % n, v = g[i]
        if (c >= 2 && g[i - 1] === v && g[i - 2] === v) return false
        if (r >= 2 && g[i - n] === v && g[i - 2 * n] === v) return false
        var rc = 0, cc = 0; for (var k = 0; k <= c; k++) if (g[r * n + k] === v) rc++
        for (k = 0; k <= r; k++) if (g[k * n + c] === v) cc++
        if (rc > n / 2 || cc > n / 2) return false
        if (c === n - 1) for (var rr = 0; rr < r; rr++) { var same = true; for (k = 0; k < n; k++) if (g[rr * n + k] !== g[r * n + k]) { same = false; break } if (same) return false }
        if (r === n - 1) for (var c2 = 0; c2 < c; c2++) { var same2 = true; for (k = 0; k < n; k++) if (g[k * n + c2] !== g[k * n + c]) { same2 = false; break } if (same2) return false }
        return true
    }
    function solve(g, i, limit, rnd) {          // counts solutions (fills g with the first)
        while (i < n * n && g[i] !== -1) { if (!valid(g, n, i)) return 0; i++ }
        if (i === n * n) return 1
        var order = rnd && Math.random() < 0.5 ? [1, 0] : [0, 1], total = 0
        for (var k = 0; k < 2 && total < limit; k++) { g[i] = order[k]; if (valid(g, n, i)) { var c = solve(g, i + 1, limit - total, rnd); if (c && rnd && total === 0) return c; total += c } }
        if (!(rnd && total)) g[i] = -1
        return total
    }
    function generate() {
        var g = []; for (var i = 0; i < n * n; i++) g.push(-1)
        solve(g, 0, 1, true); var s = g.slice(), p = s.slice()
        var order = []; for (i = 0; i < n * n; i++) order.push(i)
        for (i = order.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = order[i]; order[i] = order[j]; order[j] = t }
        var until = Date.now() + 400          // stop thinning out after a while: the puzzle stays unique, it just keeps more givens
        order.forEach(function(k) { if (Date.now() > until) return; var keep = p[k]; p[k] = -1; var test = p.slice(); if (bn.solve(test, 0, 2, false) !== 1) p[k] = keep })
        sol = s; given = p.map(function(x) { return x !== -1 }); cells = p; solved = false; bad = []; hints = 0; clearHint()
    }
    function check() {
        var full = cells.indexOf(-1) < 0, b = []
        for (var i = 0; i < n * n; i++) if (cells[i] !== -1) { var r = Math.floor(i / n), c = i % n, v = cells[i]
            if ((c >= 2 && cells[i - 1] === v && cells[i - 2] === v) || (r >= 2 && cells[i - n] === v && cells[i - 2 * n] === v)) { b.push(i); b.push(c >= 2 && cells[i - 1] === v ? i - 1 : i - n) } }
        bad = b; solved = full && !b.length && cells.every(function(v, k) { return v === bn.sol[k] })
    }
    Component.onCompleted: { generate(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    readonly property real cell: 820 / n
    AppHeader { id: hd; title: root.t("Binary Puzzle"); note: bn.n + "×" + bn.n + (bn.solved && bn.hints ? (bn.hints > 1 ? root.t(" · %1 HINTS", bn.hints) : root.t(" · 1 HINT")) : "") }
    Serif { id: rules; anchors.top: hd.bottom; anchors.topMargin: 4; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(27); color: "#777"
            text: root.t("No more than two of the same next to each other · every row and column has as many 0s as 1s · no two rows or columns alike") }
    Grid { id: grid; anchors.top: rules.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; columns: bn.n; spacing: 4
        Repeater { model: bn.n * bn.n
            Rectangle { width: bn.cell - 4; height: width; radius: 10
                readonly property int v: bn.cells[index] === undefined ? -1 : bn.cells[index]
                color: v === -1 ? "#f2f2f2" : v === 0 ? "#cfe0f7" : "#f7d0d2"; border.width: bn.bad.indexOf(index) >= 0 ? 6 : 2
                border.color: bn.bad.indexOf(index) >= 0 ? root.accent : bn.given[index] ? "black" : "#bbb"
                Text { anchors.centerIn: parent; visible: parent.v !== -1; text: parent.v; font.family: root.serif; font.pixelSize: root.fs(bn.cell * 0.62)
                       font.weight: bn.given[index] ? Font.Bold : Font.Normal; color: parent.v === 0 ? root.blue : root.accent }
                MouseArea { anchors.fill: parent; onClicked: if (!bn.given[index] && !bn.solved) { var a = bn.cells.slice(); a[index] = a[index] === -1 ? 0 : a[index] === 0 ? 1 : -1; bn.cells = a; bn.check() } }
                Rectangle { visible: bn.hintCells.indexOf(index) >= 0; anchors.fill: parent; radius: 10; color: "transparent"; border.width: 8; border.color: "black" } } } }
    Serif { anchors.top: grid.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(bn.hintText ? 32 : 48); font.weight: Font.DemiBold
            color: bn.solved ? root.green : bn.hintText ? "black" : "#777"; text: bn.solved ? root.t("Solved!") : bn.hintText ? root.t(bn.hintText) : root.t("Tap to cycle 0 · 1 · empty") }
    // hint texts from HintsGrid.binary (a shared library):
    // t: "Two %1s side by side: a third %1 is not allowed, so this is %2"
    // t: "A %1 on each side: this can't be %1 too, so it is %2"
    // t: "Row %1 already has %2 %3s, so the rest are %4"
    // t: "Column %1 already has %2 %3s, so the rest are %4"
    // t: "This %1 is wrong. Clear it and try again"
    // t: "Reveal: this square is %1"
    // t: "No hint: nothing is left to fill"
    Row { anchors.bottom: parent.bottom; spacing: 18
        Repeater { model: [6, 8, 10]; Btn { width: 140; label: modelData + "×" + modelData; filled: bn.n === modelData; onClicked: { bn.n = modelData; bn.generate() } } }
        Btn { width: 190; label: root.t("New puzzle"); size: 28; onClicked: bn.generate() }
        Btn { width: 170; label: root.t("Hint"); visible: bn.hintOn && !bn.solved; onClicked: bn.showHint() } }
}

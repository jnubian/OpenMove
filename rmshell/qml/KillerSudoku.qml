import QtQuick
import "HintsGrid.js" as HG
Item {
    id: ks
    property var sol: []
    property var cage: []                     // cage id per cell
    property var cages: []                    // [{cells, sum, color}]
    property var vals: []
    property var given: []
    property int sel: -1
    property var bad: []
    property bool solved: false
    readonly property var tints: ["#fde2e3", "#dbe8fb", "#dcefe1", "#fdf0cf", "#efe0f7", "#e0f4f4"]
    function shuffled(a) { a = a.slice(); for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t } return a }
    function newGame() {
        var rows = [], cols = [], bands = shuffled([0, 1, 2]), stacks = shuffled([0, 1, 2])
        for (var b = 0; b < 3; b++) { var rr = shuffled([0, 1, 2]), cc = shuffled([0, 1, 2]); for (var k = 0; k < 3; k++) { rows.push(bands[b] * 3 + rr[k]); cols.push(stacks[b] * 3 + cc[k]) } }
        var dg = shuffled([1, 2, 3, 4, 5, 6, 7, 8, 9]), s = []
        for (var r = 0; r < 9; r++) for (var c = 0; c < 9; c++) s.push(dg[(3 * (rows[r] % 3) + Math.floor(rows[r] / 3) + cols[c]) % 9])
        // grow random cages of 1–4 cells without repeated digits
        var id = [], list = []; for (var i = 0; i < 81; i++) id.push(-1)
        shuffled([...Array(81).keys()]).forEach(function(start) {
            if (id[start] >= 0) return
            var cells = [start], size = 2 + Math.floor(Math.random() * 3); id[start] = list.length
            while (cells.length < size) {
                var opts = []
                cells.forEach(function(x) { [[-1, 0], [1, 0], [0, -1], [0, 1]].forEach(function(d) { var r2 = Math.floor(x / 9) + d[0], c2 = x % 9 + d[1], y = r2 * 9 + c2
                    if (r2 >= 0 && r2 < 9 && c2 >= 0 && c2 < 9 && id[y] < 0 && !cells.some(function(z) { return s[z] === s[y] })) opts.push(y) }) })
                if (!opts.length) break
                var pick = opts[Math.floor(Math.random() * opts.length)]; id[pick] = list.length; cells.push(pick)
            }
            list.push({ cells: cells, sum: cells.reduce(function(a, x) { return a + s[x] }, 0), color: 0 })
        })
        // colour cages so neighbours differ
        list.forEach(function(cg, ci) { var used = {}
            cg.cells.forEach(function(x) { [[-1, 0], [1, 0], [0, -1], [0, 1]].forEach(function(d) { var r2 = Math.floor(x / 9) + d[0], c2 = x % 9 + d[1]
                if (r2 >= 0 && r2 < 9 && c2 >= 0 && c2 < 9) { var o = id[r2 * 9 + c2]; if (o !== ci && o < ci) used[list[o].color] = true } }) })
            for (var t = 0; t < 6; t++) if (!used[t]) { cg.color = t; break } })
        var g = []; for (i = 0; i < 81; i++) g.push(false)
        shuffled([...Array(81).keys()]).slice(0, 10).forEach(function(x) { g[x] = true })
        hints = 0; sol = s; cage = id; cages = list; given = g; vals = s.map(function(v, x) { return g[x] ? v : 0 }); sel = -1; bad = []; solved = false
    }
    property var hintCells: []
    property var hintRefs: []
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintCells = []; hintRefs = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        var h = HG.killer(ks.vals, ks.sol, ks.given, ks.cages, ks.cage, ks.sel)
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintRefs = h.refs || []; hintText = h.text
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: ks.clearHint() }
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    onValsChanged: clearHint()
    onSelChanged: clearHint()
    function setVal(d) { if (sel < 0 || given[sel] || solved) return; var a = vals.slice(); a[sel] = d; vals = a; check() }
    function check() {
        var b = []
        for (var i = 0; i < 81; i++) { var v = vals[i]; if (!v) continue; var r = Math.floor(i / 9), c = i % 9
            for (var k = 0; k < 9; k++) { var j1 = r * 9 + k, j2 = k * 9 + c, j3 = (r - r % 3 + Math.floor(k / 3)) * 9 + c - c % 3 + k % 3
                if ((j1 !== i && vals[j1] === v) || (j2 !== i && vals[j2] === v) || (j3 !== i && vals[j3] === v)) { b.push(i); break } } }
        cages.forEach(function(cg) { var vs = cg.cells.map(function(x) { return ks.vals[x] }), sum = vs.reduce(function(a, x) { return a + x }, 0)
            var dup = vs.some(function(x, i) { return x && vs.indexOf(x) !== i })
            if (dup || sum > cg.sum || (vs.every(function(x) { return x }) && sum !== cg.sum)) cg.cells.forEach(function(x) { if (ks.vals[x] && b.indexOf(x) < 0) b.push(x) }) })
        bad = b; solved = vals.indexOf(0) < 0 && !b.length
    }
    Component.onCompleted: { newGame(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    AppHeader { id: hd; title: root.t("Killer Sudoku"); note: ks.solved ? (ks.hints ? (ks.hints > 1 ? root.t("SOLVED · %1 HINTS", ks.hints) : root.t("SOLVED · 1 HINT")) : root.t("SOLVED")) : "" }
    Item {
        id: board; anchors.top: hd.bottom; anchors.topMargin: 14; width: 858; height: 858
        Grid { x: 3; y: 3; columns: 9
            Repeater { model: 81
                Rectangle { width: 94; height: 94
                    readonly property var cg: ks.cages.length ? ks.cages[ks.cage[index]] : null
                    color: ks.sel === index ? "#fff0b3" : cg ? ks.tints[cg.color] : "white"; border.color: "#c8c8c8"; border.width: 1
                    readonly property int myCage: ks.cage[index]
                    readonly property bool eT: index < 9 || ks.cage[index - 9] !== myCage
                    readonly property bool eB: index >= 72 || ks.cage[index + 9] !== myCage
                    readonly property bool eL: index % 9 === 0 || ks.cage[index - 1] !== myCage
                    readonly property bool eR: index % 9 === 8 || ks.cage[index + 1] !== myCage
                    Rectangle { visible: parent.eT; x: 0; y: 0; width: parent.width; height: 3; color: "#333" }
                    Rectangle { visible: parent.eB; x: 0; y: parent.height - 3; width: parent.width; height: 3; color: "#333" }
                    Rectangle { visible: parent.eL; x: 0; y: 0; width: 3; height: parent.height; color: "#333" }
                    Rectangle { visible: parent.eR; x: parent.width - 3; y: 0; width: 3; height: parent.height; color: "#333" }
                    Text { visible: !!parent.cg && Math.min.apply(null, parent.cg.cells) === index
                           x: 5; y: 2; text: parent.cg ? parent.cg.sum : ""; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(18); color: "#444" }
                    Text { anchors.centerIn: parent; anchors.verticalCenterOffset: 4; visible: ks.vals[index] > 0; text: ks.vals[index] || ""
                           font.family: ks.given[index] ? root.sans : root.serif; font.weight: ks.given[index] ? Font.Bold : Font.DemiBold; font.pixelSize: root.fs(ks.given[index] ? 44 : 54)
                           color: ks.bad.indexOf(index) >= 0 ? root.accent : ks.given[index] ? "black" : root.blue }
                    MouseArea { anchors.fill: parent; onClicked: ks.sel = index }
    Rectangle { visible: ks.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 6; border.color: root.accent } } } }
        PenCells { cellsX: 9; cellsY: 9; cellW: 94; cellH: 94; originX: 3; originY: 3; testPick: function () { return [ks.given.indexOf(false)] }
                   onTapped: (c) => ks.sel = c
                   onWritten: (c, v) => { ks.sel = c; ks.setVal(v) }
                   onCleared: (c) => { ks.sel = c; ks.setVal(0) } }
        Repeater { model: 4; Rectangle { x: index * 282; width: 6; height: 852; color: "black" } }
        Repeater { model: 4; Rectangle { y: index * 282; height: 6; width: 852; color: "black" } }
    }
    Serif { anchors.top: board.bottom; anchors.topMargin: 10; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: ks.solved ? root.green : ks.hintText ? "black" : "#777"
            text: ks.solved ? root.t("Solved!") : ks.hintText ? root.t(ks.hintText) : root.t("Sudoku rules · each coloured cage adds up to its number · no repeats in a cage") }
    // hint texts from HintsGrid.killer (a shared library):
    // t: "The cage adds up to %1 and the rest of it makes %2, so this square is %3"
    // t: "Only %1 fits here: %2"
    // t: "This %1 is wrong. Only %2 fits here: %3"
    // t: "its row, column, box and cage rule out the rest"
    // t: "Only this square in its %1 can be %2: the others are blocked"
    // t: "This %1 is wrong. Only this square in its %2 can be %3: the others are blocked"
    // t: "row"
    // t: "column"
    // t: "box"
    // t: "This %1 is wrong. Clear it and try again"
    // t: "Reveal: this square is %1"
    // t: "No hint: nothing is left to fill"
    Row { id: pad; anchors.bottom: ctl.top; anchors.bottomMargin: 14; spacing: 8
        Repeater { model: 9; Btn { width: 78; height: 100; size: 40; label: index + 1; onClicked: ks.setVal(index + 1) } }
        Btn { width: 78; height: 100; size: 24; label: root.t("Del"); onClicked: ks.setVal(0) } }
    Row { id: ctl; anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 570; label: root.t("New puzzle"); filled: ks.solved; onClicked: ks.newGame() }
        Btn { width: 270; label: root.t("Hint"); visible: ks.hintOn && !ks.solved; onClicked: ks.showHint() } }
}

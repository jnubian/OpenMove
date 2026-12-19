import QtQuick
import "Kakuro.js" as K
import "HintsGrid.js" as HG
Item {
    id: kk
    property int n: 8
    property var puz: null
    property var vals: ({})
    property int sel: -1
    property var bad: []
    property bool solved: false
    property var hintCells: []
    property var hintRefs: []
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintCells = []; hintRefs = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        var h = HG.kakuro(kk.puz, kk.vals, kk.bad, kk.sel)
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintRefs = h.refs || []; hintText = root.t(h.text)
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: kk.clearHint() }
    // hint texts from HintsGrid.js kakuro():
    // t: "These squares break a run: a repeat or a wrong total"
    // t: "The rest of this run adds up to %1, so this square is %2"
    // t: "Only %1 fits here: the run totals and the digits already used rule out the rest"
    // t: "No hint: nothing is left to fill"
    // t: "No hint: nothing is forced yet. Check your digits"
    // t: "Reveal: this square is %1"
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    onValsChanged: clearHint()
    onSelChanged: clearHint()
    function newGame() { puz = K.generate(n); vals = {}; sel = -1; bad = []; solved = false; hints = 0; clearHint() }
    function setVal(d) {
        if (sel < 0 || solved) return
        var o = JSON.parse(JSON.stringify(vals)); if (d) o[sel] = d; else delete o[sel]; vals = o; check()
    }
    function check() {
        var b = [], full = true
        puz.runs.forEach(function(rn) {
            var vs = rn.cells.map(function(ci) { return kk.vals[ci] || 0 }), sum = vs.reduce(function(a, x) { return a + x }, 0)
            var filled = vs.every(function(x) { return x }), dup = vs.filter(function(x, i) { return x && vs.indexOf(x) !== i }).length > 0
            if (!filled) full = false
            if (dup || (filled && sum !== puz.cells[rn.clue][rn.dir]) || sum > puz.cells[rn.clue][rn.dir]) rn.cells.forEach(function(ci) { if (kk.vals[ci]) b.push(ci) })
        })
        bad = b; solved = full && !b.length
    }
    Component.onCompleted: { newGame(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    readonly property real cell: 858 / n
    AppHeader { id: hd; title: root.t("Kakuro"); note: kk.n + "×" + kk.n + (kk.solved && kk.hints ? " · " + (kk.hints > 1 ? root.t("%1 HINTS", kk.hints) : root.t("1 HINT")) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 2; width: 858; font.pixelSize: root.fs(27); color: "#777"; wrapMode: Text.WordWrap
            text: root.t("Each run adds up to its clue (▸ across, ▾ down) · no repeats in a run") }
    Grid { id: grid; anchors.top: sub.bottom; anchors.topMargin: 14; columns: kk.n
        Repeater { model: kk.puz ? kk.puz.cells : []
            Rectangle { width: kk.cell; height: kk.cell; border.width: 1; border.color: "#888"
                color: !modelData.w ? "#2b2b2b" : kk.sel === index ? "#fff3d6" : "white"
                Rectangle { visible: !modelData.w && (modelData.a || modelData.d); anchors.centerIn: parent
                            width: parent.width * 1.414; height: 2; rotation: 45; color: "#999" }
                Text { visible: !modelData.w && modelData.a > 0; anchors.right: parent.right; anchors.rightMargin: 6; y: 4; text: modelData.a || ""
                       color: "white"; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(kk.cell * 0.3) }
                Text { visible: !modelData.w && modelData.d > 0; x: 6; anchors.bottom: parent.bottom; anchors.bottomMargin: 2; text: modelData.d || ""
                       color: "#f2c200"; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(kk.cell * 0.3) }
                Text { visible: modelData.w && kk.vals[index] !== undefined; anchors.centerIn: parent; text: kk.vals[index] || ""
                       font.family: root.serif; font.weight: Font.DemiBold; font.pixelSize: root.fs(kk.cell * 0.6); color: kk.bad.indexOf(index) >= 0 ? root.accent : kk.solved ? root.green : root.blue }
                MouseArea { anchors.fill: parent; enabled: modelData.w; onClicked: kk.sel = index }
    Rectangle { visible: kk.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 6; border.color: root.accent } } } }
    PenCells { x: grid.x; y: grid.y; cellsX: kk.n; cellsY: kk.n; cellW: kk.cell; cellH: kk.cell
               testPick: function () { for (var i = 0; i < kk.n * kk.n; i++) if (kk.puz && kk.puz.cells[i] && kk.puz.cells[i].w) return [i]; return [] }
               onTapped: (c) => { if (kk.puz && kk.puz.cells[c] && kk.puz.cells[c].w) kk.sel = c }
               onWritten: (c, v) => { if (kk.puz && kk.puz.cells[c] && kk.puz.cells[c].w) { kk.sel = c; kk.setVal(v) } }
               onCleared: (c) => { if (kk.puz && kk.puz.cells[c] && kk.puz.cells[c].w) { kk.sel = c; kk.setVal(0) } } }
    Serif { id: st; anchors.top: grid.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(kk.hintText ? 32 : 44); font.weight: Font.DemiBold
            color: kk.solved ? root.green : kk.hintText ? "black" : "#777"; text: kk.solved ? root.t("Solved!") : kk.hintText ? kk.hintText : kk.bad.length ? root.t("Something doesn't add up") : root.t("Tap a white square, then a digit") }
    Row { id: pad; anchors.bottom: ctl.top; anchors.bottomMargin: 14; spacing: 8
        Repeater { model: 9; Btn { width: 78; height: 92; size: 38; label: index + 1; onClicked: kk.setVal(index + 1) } }
        Btn { width: 78; height: 92; size: 24; label: root.t("Del"); onClicked: kk.setVal(0) } }
    Row { id: ctl; anchors.bottom: parent.bottom; spacing: 18
        Repeater { model: [6, 8, 10]; Btn { width: 140; label: modelData + "×" + modelData; filled: kk.n === modelData; onClicked: { kk.n = modelData; kk.newGame() } } }
        Btn { width: 190; label: root.t("New puzzle"); size: 28; onClicked: kk.newGame() }
        Btn { width: 170; label: root.t("Hint"); visible: kk.hintOn && !kk.solved; onClicked: kk.showHint() } }
}

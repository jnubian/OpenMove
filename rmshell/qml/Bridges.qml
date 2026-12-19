import QtQuick
import "Bridges.js" as B
import "HintsLogic.js" as HL
Item {
    id: bg
    property int n: 7
    property var puz: null
    property var edges: []
    property var br: []
    property var hist: []
    property int sel: -1
    property string note: ""
    property bool solved: false
    property var stats: ({})
    readonly property real cell: 858 / n
    readonly property real dia: Math.min(cell * 0.74, 84)
    function sums() {
        var s = puz.islands.map(function() { return 0 })
        edges.forEach(function(e, k) { s[e.a] += br[k]; s[e.b] += br[k] })
        return s
    }
    property var tot: []
    function mk(size) {
        n = size
        puz = B.generate(size)
        edges = B.edgesOf(puz.islands, size)
        br = edges.map(function() { return 0 })
        hist = []; sel = -1; note = ""; solved = false; hints = 0; clearHint()
        refresh(); save()
    }
    function refresh() {
        tot = sums()
        var ok = true
        for (var i = 0; i < tot.length; i++) if (tot[i] !== puz.islands[i].d) ok = false
        var was = solved
        solved = ok && B.connected(puz.islands, edges, br)
        if (ok && !solved) note = root.t("All numbers met, but the islands are not all linked")
        else if (solved) note = ""
        if (solved && !was) { var s = JSON.parse(JSON.stringify(stats)); s[n] = (s[n] || 0) + 1; stats = s }
    }
    function save() { sys.writeData("bridges", JSON.stringify({ n: n, puz: puz, br: br, stats: stats })) }
    function load() {
        try {
            var o = JSON.parse(sys.readData("bridges") || "null")
            stats = (o && o.stats) || {}
            if (o && o.puz && o.puz.islands) {
                n = o.n; puz = o.puz; edges = B.edgesOf(puz.islands, n)
                br = o.br && o.br.length === edges.length ? o.br : edges.map(function() { return 0 })
                var st = stats; refresh(); stats = st; return
            }
        } catch (e) {}
        mk(7)
    }
    function blocked(k) {
        var cr = B.crossings(edges)[k]
        for (var i = 0; i < cr.length; i++) if (br[cr[i]] > 0) return true
        return false
    }
    function setBr(k, v) { var h = hist.slice(); h.push(br.slice()); hist = h.slice(-60)
        var b = br.slice(); b[k] = v; br = b; refresh(); save() }
    function tap(i) {
        if (solved) return
        note = ""
        if (sel < 0 || sel === i) { sel = sel === i ? -1 : i; return }
        var k = -1
        for (var q = 0; q < edges.length; q++) if ((edges[q].a === sel && edges[q].b === i) || (edges[q].b === sel && edges[q].a === i)) k = q
        if (k < 0) { sel = i; return }
        if (br[k] === 0 && blocked(k)) { note = root.t("A bridge already crosses that line"); sel = -1; return }
        sel = -1
        setBr(k, (br[k] + 1) % 3)
    }
    function undo() { if (!hist.length || solved) return; br = hist[hist.length - 1]; hist = hist.slice(0, -1); sel = -1; note = ""; refresh(); save() }
    function clearAll() { if (solved) return; var h = hist.slice(); h.push(br.slice()); hist = h; br = edges.map(function() { return 0 }); sel = -1; note = ""; refresh(); save() }
    property var hintCells: []
    property int hintEdge: -1
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintCells = []; hintEdge = -1; hintText = ""; hintTimer.stop() }
    // hint texts from HintsLogic.js bridges():
    // t: "This bridge is wrong. Take one away"
    // t: "The %1 needs %2 more and has room for exactly %3: every line from it gets filled"
    // t: "The %1 needs %2 more and its other lines can carry only %3: this line needs a bridge"
    // t: "Reveal: a bridge goes between these two"
    // t: "No hint: every bridge is placed"
    function hint() {                  // marks the two islands and the line between them, and says why
        if (solved) return
        var h = HL.bridges(puz.islands, edges, br, puz.sol, B.crossings(edges))
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintEdge = h.edge === undefined ? -1 : h.edge; hintText = root.t(h.text)
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: bg.clearHint() }
    onBrChanged: clearHint()
    onSelChanged: clearHint()
    Component.onCompleted: { load(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(hint) }

    AppHeader { id: hd; title: root.t("Bridges"); note: bg.n + "×" + bg.n + " · " + root.t("SOLVED %1", bg.stats[bg.n] || 0) + (bg.hints ? " · " + (bg.hints > 1 ? root.t("%1 HINTS", bg.hints) : root.t("1 HINT")) : "") }
    Row { id: sizes; anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 12; anchors.horizontalCenter: parent.horizontalCenter
        Repeater { model: [7, 9, 10]
            Btn { width: 150; height: 80; size: 30; label: modelData + "×" + modelData; filled: bg.n === modelData
                  onClicked: if (bg.n !== modelData || bg.solved) bg.mk(modelData) } }
        Btn { width: 220; height: 80; size: 30; label: root.t("New puzzle"); onClicked: bg.mk(bg.n) } }
    Rectangle {
        id: board; anchors.top: sizes.bottom; anchors.topMargin: 14; width: 858; height: 858; color: "white"; border.width: 2; border.color: "#bbb"
        Repeater { model: bg.hintEdge >= 0 && bg.puz ? [bg.hintEdge] : []     // halo behind the hinted line
            Item {
                readonly property var e: bg.edges[modelData]
                readonly property var ia: bg.puz.islands[e.a]
                readonly property var ib: bg.puz.islands[e.b]
                x: (ia.x + 0.5) * bg.cell; y: (ia.y + 0.5) * bg.cell
                width: (ib.x - ia.x) * bg.cell; height: (ib.y - ia.y) * bg.cell
                Rectangle { color: root.accent
                    x: e.h ? 0 : -8; y: e.h ? -8 : 0
                    width: e.h ? parent.width : 16; height: e.h ? 16 : parent.height }
            } }
        Repeater { model: bg.edges.length
            Item {
                readonly property var e: bg.edges[index]
                readonly property int cnt: bg.br[index] || 0
                readonly property var ia: e ? bg.puz.islands[e.a] : null
                readonly property var ib: e ? bg.puz.islands[e.b] : null
                visible: cnt > 0
                x: ia ? (ia.x + 0.5) * bg.cell : 0; y: ia ? (ia.y + 0.5) * bg.cell : 0
                width: ia && ib ? (ib.x - ia.x) * bg.cell : 0; height: ia && ib ? (ib.y - ia.y) * bg.cell : 0
                readonly property bool hz: e ? e.h : true
                Rectangle { color: bg.solved ? root.green : "black"
                    x: hz ? 0 : (cnt === 2 ? -9 : -2); y: hz ? (cnt === 2 ? -9 : -2) : 0
                    width: hz ? parent.width : 4; height: hz ? 4 : parent.height }
                Rectangle { visible: cnt === 2; color: bg.solved ? root.green : "black"
                    x: hz ? 0 : 5; y: hz ? 5 : 0
                    width: hz ? parent.width : 4; height: hz ? 4 : parent.height }
            } }
        Repeater { model: bg.puz ? bg.puz.islands.length : 0
            Item {
                readonly property var s: bg.puz.islands[index]
                readonly property int have: bg.tot[index] || 0
                x: s.x * bg.cell; y: s.y * bg.cell; width: bg.cell; height: bg.cell
                Rectangle { anchors.centerIn: parent; width: bg.dia; height: bg.dia; radius: bg.dia / 2
                    border.width: bg.sel === index ? 7 : 3
                    border.color: bg.sel === index ? root.blue : have > s.d ? root.accent : have === s.d ? root.green : "black"
                    color: have > s.d ? "#f7d0d2" : have === s.d ? "#d6eedc" : "white"
                    Text { anchors.centerIn: parent; text: s.d; font.family: root.serif; font.pixelSize: root.fs(bg.dia * 0.62); font.weight: Font.DemiBold } }
                MouseArea { anchors.fill: parent; onClicked: bg.tap(index) }
                Rectangle { visible: bg.hintCells.indexOf(index) >= 0; anchors.centerIn: parent; width: bg.dia + 22; height: width; radius: width / 2
                            color: "transparent"; border.width: 6; border.color: root.accent }
            } }
    }
    Serif { id: msg; anchors.top: board.bottom; anchors.topMargin: 10; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(34)
            wrapMode: Text.WordWrap; color: bg.solved ? root.green : bg.hintText ? "black" : bg.note ? root.accent : "#777"; font.weight: bg.solved ? Font.DemiBold : Font.Normal
            text: bg.solved ? root.t("Solved! Every island is linked.") : bg.hintText ? bg.hintText : bg.note ? bg.note : bg.sel >= 0 ? root.t("Now tap a neighbouring island") : root.t("Tap one island, then another in line with it") }
    Row { anchors.bottom: parent.bottom; spacing: 10; anchors.horizontalCenter: parent.horizontalCenter
        Btn { width: 204; height: 90; size: 30; label: root.t("Undo"); dim: !bg.hist.length; onClicked: bg.undo() }
        Btn { width: 204; height: 90; size: 30; label: root.t("Hint"); visible: root.setting("games.hints", true) !== false && !bg.solved; onClicked: bg.hint() }
        Btn { width: 204; height: 90; size: 30; label: root.t("Clear"); onClicked: bg.clearAll() }
        Btn { width: 204; height: 90; size: 30; label: root.t("New"); filled: bg.solved; onClicked: bg.mk(bg.n) } }
}

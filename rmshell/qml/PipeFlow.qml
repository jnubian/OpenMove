import QtQuick
import "PipeFlow.js" as PF
Item {
    id: pf
    readonly property var sizes: [5, 6, 7]
    property int sizeIdx: 0
    readonly property int n: sizes[sizeIdx]
    readonly property real cs: 858 / n
    readonly property real pw: cs * 0.2           // pipe width
    readonly property int src: Math.floor(n / 2) * n + Math.floor(n / 2)
    property var base: []                          // solution orientation of each tile
    property var rot: []                           // current rotation (0-3 clockwise)
    property var start: []                         // rotations at the start of this puzzle
    property var hist: []
    property int moves: 0
    property var best: [-1, -1, -1]
    property var wins: [0, 0, 0]
    property string msg: ""
    property int hints: 0
    property int hintCell: -1
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property var litCells: PF.lit(n, base, rot, src)
    readonly property bool solved: base.length > 0 && litCells.length === n * n
    readonly property int connected: litCells.length

    function save() { sys.writeData("pipeflow", JSON.stringify({ sizeIdx: sizeIdx, best: best, wins: wins })) }
    function newGame(si) {
        sizeIdx = si
        var k = sizes[si]
        base = PF.tree(k)
        var r = [], i, tries = 0
        do {
            r = []
            for (i = 0; i < k * k; i++) r.push(Math.floor(Math.random() * 4))
            tries++
            var probe = PF.lit(k, base, r, Math.floor(k / 2) * k + Math.floor(k / 2))
        } while (probe.length === k * k && tries < 50)
        rot = r; start = r.slice(); hist = []; moves = 0; hints = 0; hintCell = -1
        msg = root.t("Turn the pipes so every tile connects to the green source")
    }
    function tap(i) {
        if (solved) return
        var h = hist.slice(); h.push(rot.slice()); hist = h.slice(-300)
        var r = rot.slice(); r[i] = (r[i] + 1) % 4; rot = r
        moves++; hintCell = -1
        if (solved) {
            var b = best.slice(), w = wins.slice()
            if (b[sizeIdx] < 0 || moves < b[sizeIdx]) b[sizeIdx] = moves
            w[sizeIdx] = w[sizeIdx] + 1
            best = b; wins = w; save()
            msg = hints > 0 ? (hints === 1 ? root.t("All connected in %1 turns and 1 hint!", moves) : root.t("All connected in %1 turns and %2 hints!", moves, hints)) : root.t("All connected in %1 turns!", moves)
        } else msg = root.t("Turn the pipes so every tile connects to the green source")
    }
    function undo() {
        if (hist.length === 0 || solved) return
        var h = hist.slice(); var prev = h.pop()
        hist = h; rot = prev; moves = Math.max(0, moves - 1); hintCell = -1
        msg = root.t("Undone")
    }
    function giveHint() {
        if (solved) return
        var h = PF.hint(n, base, rot, src)
        if (!h) { msg = root.t("No hint: every pipe is already in place"); return }
        hintCell = h.cell; hints++; hintTimer.restart()
        msg = h.turns === 1 ? root.t("Turn the ringed pipe 1 time to link it towards the source") : root.t("Turn the ringed pipe %1 times to link it towards the source", h.turns)
    }
    function restart() { hintCell = -1; rot = start.slice(); hist = []; moves = 0; msg = root.t("Back to the starting pipes") }

    Timer { id: hintTimer; interval: 8000; onTriggered: pf.hintCell = -1 }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(function() { giveHint() })
        var si = 0
        try {
            var d = JSON.parse(sys.readData("pipeflow") || "{}")
            if (d.best && d.best.length === 3) best = d.best
            if (d.wins && d.wins.length === 3) wins = d.wins
            if (d.sizeIdx !== undefined) si = d.sizeIdx
        } catch (e) {}
        newGame(si)
    }

    AppHeader { id: hd; title: root.t("Pipes"); note: pf.n + "×" + pf.n + " · " + (pf.solved && pf.hints > 0 ? (pf.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", pf.hints)) : root.t("%1 CONNECTED", pf.wins[pf.sizeIdx])) }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
            color: pf.solved ? root.green : "black"; text: pf.msg }
    Serif { id: info; anchors.top: st.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(28); color: "#444"
            text: root.t("Connected %1 of %2", pf.connected, pf.n * pf.n) + "   ·   " + root.t("Turns %1", pf.moves) + "   ·   " + root.t("Best %1", pf.best[pf.sizeIdx] < 0 ? root.t("none") : pf.best[pf.sizeIdx]) }

    Item {
        id: board
        anchors.top: info.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; height: 858
        Rectangle { anchors.fill: parent; color: "white" }
        Repeater {
            model: pf.n * pf.n
            Item {
                id: tile
                readonly property int tIdx: index
                readonly property int em: PF.rotated(pf.base[tIdx] || 0, pf.rot[tIdx] || 0)   // || 0: the board can be a size ahead of the arrays
                readonly property bool isLit: pf.litCells.indexOf(tIdx) >= 0
                readonly property real half: pf.cs / 2
                x: (tIdx % pf.n) * pf.cs; y: Math.floor(tIdx / pf.n) * pf.cs; width: pf.cs; height: pf.cs
                Rectangle { anchors.fill: parent; color: tIdx === pf.src ? "#d6eedc" : "white"; border.width: 2; border.color: "#c4c4c4" }
                Rectangle { visible: (tile.em & 1) !== 0; x: tile.half - pf.pw / 2; y: 0; width: pf.pw; height: tile.half + pf.pw / 2
                            color: tile.isLit ? root.blue : "#333" }
                Rectangle { visible: (tile.em & 2) !== 0; x: tile.half - pf.pw / 2; y: tile.half - pf.pw / 2; width: tile.half + pf.pw / 2; height: pf.pw
                            color: tile.isLit ? root.blue : "#333" }
                Rectangle { visible: (tile.em & 4) !== 0; x: tile.half - pf.pw / 2; y: tile.half - pf.pw / 2; width: pf.pw; height: tile.half + pf.pw / 2
                            color: tile.isLit ? root.blue : "#333" }
                Rectangle { visible: (tile.em & 8) !== 0; x: 0; y: tile.half - pf.pw / 2; width: tile.half + pf.pw / 2; height: pf.pw
                            color: tile.isLit ? root.blue : "#333" }
                Rectangle { x: tile.half - pf.pw * 0.65; y: tile.half - pf.pw * 0.65; width: pf.pw * 1.3; height: width; radius: width / 2
                            color: tile.tIdx === pf.src ? root.green : tile.isLit ? root.blue : "#333" }
                Rectangle { visible: pf.hintCell === tile.tIdx; anchors.fill: parent; anchors.margins: 3; color: "transparent"; border.width: 6; border.color: "black" }
                MouseArea { anchors.fill: parent; onClicked: pf.tap(tile.tIdx) }
            }
        }
    }
    Row { id: r1; anchors.top: board.bottom; anchors.topMargin: 22; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { width: pf.hintsOn ? 204 : 274; label: root.t("‹ Undo"); dim: pf.hist.length === 0 || pf.solved; onClicked: pf.undo() }
        Btn { visible: pf.hintsOn; width: 204; label: root.t("Hint"); dim: pf.solved; onClicked: pf.giveHint() }
        Btn { width: pf.hintsOn ? 204 : 274; label: root.t("Restart"); onClicked: pf.restart() }
        Btn { width: pf.hintsOn ? 204 : 274; label: root.t("New"); filled: pf.solved; onClicked: pf.newGame(pf.sizeIdx) } }
    Btn { anchors.top: r1.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; width: 858
          label: root.t("Board %1×%2  (tap to change size)", pf.n, pf.n)
          onClicked: { pf.newGame((pf.sizeIdx + 1) % 3); pf.save() } }
}

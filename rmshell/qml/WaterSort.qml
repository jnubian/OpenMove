import QtQuick
import "WaterSort.js" as W
Item {
    id: ws
    readonly property var names: [root.t("Easy"), root.t("Medium"), root.t("Hard")]
    readonly property var colourCounts: [3, 4, 5]
    readonly property var cols: [root.accent, root.green, root.blue, root.amber, "#111111"]
    property int level: 0
    property var tb: []                  // current tubes
    property var start: []               // tubes at the start of this level (for Restart)
    property var hist: []                // previous states for Undo
    property int sel: -1                 // lifted tube, -1 if none
    property int moves: 0
    property int hintF: -1
    property int hintT: -1
    property int hints: 0
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property var best: [-1, -1, -1]     // fewest moves per level, -1 = none yet
    property var wins: [0, 0, 0]
    property int optimal: 0             // a known solution length for this level
    property string msg: ""
    readonly property int count: tb.length
    readonly property real slot: 858 / Math.max(1, count)
    readonly property real tw: Math.min(100, slot * 0.78)
    readonly property real layerH: 110
    readonly property real tubeH: W.CAP * layerH + 24
    readonly property bool done: tb.length > 0 && W.solved(tb)
    // stuck: no pour left, or only pointless ones (a bounded search finds no way to sort it; when its cap is hit we say nothing)
    readonly property bool stuck: tb.length > 0 && !done && W.status(tb) === "stuck"

    function save() { sys.writeData("watersort", JSON.stringify({ level: level, best: best, wins: wins })) }
    function mk(lv) {
        level = lv
        var g = W.generate(colourCounts[lv])
        if (!g) { msg = root.t("Could not shuffle a level. Try again"); return }
        tb = g.tubes; start = g.tubes.map(function (x) { return x.slice() })
        optimal = g.optimal
        hist = []; sel = -1; moves = 0; hintF = -1; hintT = -1; hints = 0
        msg = root.t("Tap a tube to lift its top colour, then tap a tube to pour it")
    }
    function commit(nt) {
        var h = hist.slice(); h.push(tb); hist = h.slice(-200)
        tb = nt; moves++; hintF = -1; hintT = -1
        if (W.solved(nt)) {
            var b = best.slice(), w = wins.slice(), lv = level
            if (b[lv] < 0 || moves < b[lv]) b[lv] = moves
            w[lv] = w[lv] + 1
            best = b; wins = w; save()
            msg = hints > 0 ? (hints === 1 ? root.t("Sorted in %1 moves and 1 hint. Shuffle again or try a harder level", moves) : root.t("Sorted in %1 moves and %2 hints. Shuffle again or try a harder level", moves, hints))
                            : root.t("Sorted in %1 moves. Shuffle again or try a harder level", moves)
            sel = -1
        }
    }
    function tap(i) {
        if (done) return
        hintF = -1; hintT = -1
        if (sel < 0) {
            if (tb[i].length === 0) { msg = root.t("That tube is empty"); return }
            sel = i; msg = root.t("Pour into a tube with the same colour on top, or an empty tube")
            return
        }
        if (i === sel) { sel = -1; msg = root.t("Put it back"); return }
        var nt = W.pour(tb, sel, i)
        if (nt) { sel = -1; commit(nt); return }
        if (tb[i].length > 0) { sel = i; msg = root.t("Pour into a tube with the same colour on top, or an empty tube"); return }
        msg = root.t("Can't pour there. Colours must match, or the tube must be empty")
    }
    function undo() {
        if (hist.length === 0 || done) return
        var h = hist.slice(); var prev = h.pop()
        hist = h; tb = prev; moves = Math.max(0, moves - 1); sel = -1; hintF = -1; hintT = -1
        msg = root.t("Undone")
    }
    function restart() {
        tb = start.map(function (x) { return x.slice() })
        hist = []; sel = -1; moves = 0; hintF = -1; hintT = -1
        msg = root.t("Level restarted")
    }
    function giveHint() {
        if (done) return
        if (stuck) { msg = root.t("No hint: no pour can finish the sort. Undo or start again."); return }
        var plan = W.solve(tb, 12000)
        if (!plan || plan.length === 0) { msg = root.t("No hint: could not find a way to finish from here. Try undoing."); return }
        hintF = plan[0].f; hintT = plan[0].t; sel = -1
        msg = root.t("Pour tube %1 into tube %2 (the ringed tubes)", hintF + 1, hintT + 1)
        hints++; hintTimer.restart()
    }

    Timer { id: hintTimer; interval: 8000; onTriggered: { ws.hintF = -1; ws.hintT = -1 } }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(giveHint)
        var lv = 0
        try {
            var d = JSON.parse(sys.readData("watersort") || "{}")
            if (d.best && d.best.length === 3) best = d.best
            if (d.wins && d.wins.length === 3) wins = d.wins
            if (d.level !== undefined) lv = d.level
        } catch (e) {}
        mk(lv)
    }

    AppHeader { id: hd; title: root.t("Water Sort"); note: ws.stuck ? root.t("NO MOVES LEFT") : ws.names[ws.level].toUpperCase() + " · " + (ws.done && ws.hints > 0 ? (ws.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", ws.hints)) : root.t("%1 SORTED", ws.wins[ws.level])) }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
            color: ws.done ? root.green : "black"; text: ws.msg }
    Serif { id: info; anchors.top: st.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(28); color: "#444"
            text: root.t("%1 colours · moves %2 · best %3", ws.colourCounts[ws.level], ws.moves, ws.best[ws.level] < 0 ? root.t("none") : ws.best[ws.level]) }

    Item {
        id: field
        anchors.top: info.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; height: ws.tubeH + 60
        Repeater {
            model: ws.count
            Item {
                id: tube
                readonly property int tIdx: index
                readonly property var content: ws.tb[tIdx] || []
                readonly property bool lifted: ws.sel === tIdx
                width: ws.tw; height: ws.tubeH
                x: ws.slot * (tIdx + 0.5) - ws.tw / 2
                y: 60 - (lifted ? 50 : 0)
                Rectangle {
                    anchors.fill: parent; color: "white"; radius: 16
                    border.width: tube.lifted ? 10 : ws.hintF === tube.tIdx || ws.hintT === tube.tIdx ? 6 : 5
                    border.color: tube.lifted ? root.blue : "black"
                }
                Repeater {
                    model: W.CAP
                    Rectangle {
                        visible: index < tube.content.length
                        x: 10; width: tube.width - 20; height: ws.layerH - 8
                        y: ws.tubeH - 12 - (index + 1) * ws.layerH + 4
                        radius: 10
                        color: visible ? ws.cols[tube.content[index]] : "white"
                    }
                }
                Rectangle { visible: ws.hintF === tube.tIdx || ws.hintT === tube.tIdx; x: -9; y: -9; width: parent.width + 18; height: parent.height + 18; radius: 22
                            color: "transparent"; border.width: 6; border.color: ws.hintF === tube.tIdx ? "black" : root.accent }
                Text { visible: ws.hintF === tube.tIdx || ws.hintT === tube.tIdx; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height + 12
                       text: ws.hintF === tube.tIdx ? root.t("FROM") : root.t("TO"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2 }
                MouseArea { anchors.fill: parent; onClicked: ws.tap(tube.tIdx) }
            }
        }
    }
    Row { id: r1; anchors.top: field.bottom; anchors.topMargin: 36; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { width: ws.hintsOn ? 274 : 417; label: root.t("‹ Undo"); dim: ws.hist.length === 0 || ws.done; onClicked: ws.undo() }
        Btn { visible: ws.hintsOn; width: 274; label: root.t("Hint"); dim: ws.done; onClicked: ws.giveHint() }
        Btn { width: ws.hintsOn ? 274 : 417; label: root.t("Restart"); onClicked: ws.restart() } }
    Row { id: r2; anchors.top: r1.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { width: 417; label: root.t("Level: %1", ws.names[ws.level]); onClicked: ws.mk((ws.level + 1) % 3) }
        NewBtn { width: 417; caption: root.t("New shuffle"); filledWhen: ws.done || ws.stuck; busy: ws.moves > 0 && !ws.done; onConfirmed: ws.mk(ws.level) } }
    Caps { visible: ws.stuck; anchors.top: r2.bottom; anchors.topMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter; text: root.t("NO MOVES LEFT. UNDO OR START AGAIN."); color: root.accent; font.pixelSize: root.fs(18) }
}

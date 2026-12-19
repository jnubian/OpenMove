import QtQuick
import "MazeWalk.js" as M
Item {
    id: mz
    readonly property var sizes: [{ n: root.t("Small"), w: 9 }, { n: root.t("Medium"), w: 13 }, { n: root.t("Large"), w: 19 }]
    property int level: 1
    readonly property int gw: sizes[level].w
    readonly property int gh: sizes[level].w
    readonly property int goal: gw * gh - 1
    readonly property real cs: 858 / gw
    readonly property real wt: Math.max(3, cs * 0.07)
    property var walls: []
    property var path: []              // revealed shortest path (cell indices)
    property int pos: 0
    property var trail: [0]           // drawn route, start cell first; pos = last cell
    property bool drawing: false
    property bool arrowsOn: false
    property int steps: 0
    property bool started: false
    property bool done: false
    property bool revealed: false
    property int elapsed: 0
    property var bests: [0, 0, 0]      // best seconds per size, 0 = none yet
    property var wins: [0, 0, 0]
    property real t0: 0
    property string msg: ""
    property int hints: 0
    property int hintCell: -1
    readonly property bool hintsOn: root.setting("games.hints", true) !== false

    function fmt(s) { var m = Math.floor(s / 60), r = s % 60; return m + ":" + (r < 10 ? "0" : "") + r }
    function save() { sys.writeData("mazewalk", JSON.stringify({ level: level, bests: bests, wins: wins })) }
    function mk(lv) {
        level = lv
        walls = M.generate(sizes[lv].w, sizes[lv].w)
        path = []; pos = 0; trail = [0]; steps = 0; started = false; done = false; revealed = false; elapsed = 0; hints = 0; hintCell = -1
        msg = root.t("Draw a line from the red dot to the green square")
    }
    function go(d) {
        if (done) return
        if (!M.open(walls, gw, gh, pos, d)) { msg = root.t("A wall is in the way"); return }
        hintCell = -1
        if (!started) { started = true; t0 = Date.now() }
        pos = (Math.floor(pos / gw) + M.DY[d]) * gw + (pos % gw + M.DX[d])
        var t = trail.slice(), j = t.indexOf(pos)
        if (j >= 0) t = t.slice(0, j + 1); else t.push(pos)
        trail = t; steps = t.length - 1
        if (pos === goal) finish()
        else msg = root.t("Keep going")
    }
    function finish() {
        done = true
        elapsed = Math.floor((Date.now() - t0) / 1000)
        var lv = level
        var w = wins.slice(); w[lv] = w[lv] + 1; wins = w
        var b = bests.slice()
        var fresh = !revealed && (b[lv] === 0 || elapsed < b[lv])
        if (fresh) b[lv] = elapsed
        bests = b
        save()
        msg = root.t("Out in %1 and %2 steps", fmt(elapsed), steps) + (fresh && b[lv] === elapsed ? root.t(" · new best!") : revealed ? root.t(" (path was shown, no record)") : "") + (hints > 0 ? " · " + (hints === 1 ? root.t("1 hint") : root.t("%1 hints", hints)) : "")
    }
    function tap(i) {
        var col = Math.floor(i % gw), row = Math.floor(i / gw)
        var px = pos % gw, py = Math.floor(pos / gw)
        var dx = col - px, dy = row - py
        if (Math.abs(dx) + Math.abs(dy) !== 1) { msg = root.t("Tap a square next to you"); return }
        for (var d = 0; d < 4; d++) if (M.DX[d] === dx && M.DY[d] === dy) { go(d); return }
    }
    // ── pen / finger drawing ──
    function cellAt(x, y) {
        var c = Math.floor(x / cs), r = Math.floor(y / cs)
        return c < 0 || r < 0 || c >= gw || r >= gh ? -1 : r * gw + c
    }
    function dirTo(a, b) {
        var dx = b % gw - a % gw, dy = Math.floor(b / gw) - Math.floor(a / gw)
        for (var d = 0; d < 4; d++) if (M.DX[d] === dx && M.DY[d] === dy) return d
        return -1
    }
    // shortest open route a→b if it is short (pen skipped a cell or two), else null
    function bridge(a, b) {
        var p = M.solve(walls, gw, gh, a, b)
        return p && p.length > 1 && p.length <= 5 ? p.slice(1) : null
    }
    function penDown(x, y) {
        if (done) return
        var c = cellAt(x, y)
        var k = trail.indexOf(c)
        if (k < 0) { drawing = false; msg = root.t("Start your line on the red route"); return }
        drawing = true; hintCell = -1
        if (k < trail.length - 1) { trail = trail.slice(0, k + 1); pos = c }
    }
    function penMove(x, y) {
        if (!drawing || done) return
        var c = cellAt(x, y)
        if (c < 0 || c === pos) return
        var k = trail.indexOf(c)
        if (k >= 0) { trail = trail.slice(0, k + 1); pos = c; steps = trail.length - 1; return }   // went back: erase
        var add = dirTo(pos, c) >= 0 && M.open(walls, gw, gh, pos, dirTo(pos, c)) ? [c] : bridge(pos, c)
        if (!add) return                       // through a wall: ignore until the pen comes back
        var t = trail.slice()
        for (var i = 0; i < add.length; i++) {
            var j = t.indexOf(add[i])
            if (j >= 0) t = t.slice(0, j + 1); else t.push(add[i])
        }
        if (!started) { started = true; t0 = Date.now() }
        trail = t; pos = t[t.length - 1]; steps = t.length - 1
        if (pos === goal) { drawing = false; finish() }
        else msg = root.t("Keep drawing")
    }
    function giveHint() {
        if (done) return
        var h = M.hint(walls, gw, gh, pos, trail, goal)
        if (!h) return
        hintCell = h.next; hints++; hintTimer.restart()
        var dn = [root.t("up"), root.t("right"), root.t("down"), root.t("left")][h.dir]
        msg = h.back ? root.t("Dead end: back up %1 to the ringed square", dn) : h.left === 1 ? root.t("Go %1 to the ringed square (1 step to the exit)", dn) : root.t("Go %1 to the ringed square (%2 steps to the exit)", dn, h.left)
    }
    function clearLine() { if (done) return; hintCell = -1; trail = [0]; pos = 0; steps = 0; msg = root.t("Line cleared. Draw from the red dot") }
    function undoLine() { if (done || trail.length < 2) return; hintCell = -1; var t = trail.slice(0, Math.max(1, trail.length - 4)); trail = t; pos = t[t.length - 1]; steps = t.length - 1 }
    function reveal() {
        revealed = true
        path = M.solve(walls, gw, gh, 0, goal)
        msg = root.t("Shortest path shown · this run will not count for the best time")
    }

    Timer { interval: 1000; repeat: true; running: mz.started && !mz.done && root.setting("games.liveTimer", true) !== false
            onTriggered: mz.elapsed = Math.floor((Date.now() - mz.t0) / 1000) }
    Timer { id: hintTimer; interval: 8000; onTriggered: mz.hintCell = -1 }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(giveHint)
        var lv = 1
        try {
            var d = JSON.parse(sys.readData("mazewalk") || "{}")
            if (d.bests && d.bests.length === 3) bests = d.bests
            if (d.wins && d.wins.length === 3) wins = d.wins
            if (d.level !== undefined) lv = d.level
        } catch (e) {}
        mk(lv)
    }

    AppHeader { id: hd; title: root.t("Maze"); note: mz.sizes[mz.level].n.toUpperCase() + " · " + (mz.done && mz.hints > 0 ? (mz.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", mz.hints)) : root.t("%1 ESCAPED", mz.wins[mz.level])) }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; height: 84; verticalAlignment: Text.AlignVCenter; maximumLineCount: 2; elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
            color: mz.done ? root.green : "black"; text: mz.msg }
    Serif { id: info; anchors.top: st.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(30); color: "#444"
            text: (mz.done || root.setting("games.liveTimer", true) !== false ? root.t("Time %1", mz.fmt(mz.elapsed)) + "   ·   " : "") + root.t("Steps %1", mz.steps) + "   ·   " + root.t("Best %1", mz.bests[mz.level] ? mz.fmt(mz.bests[mz.level]) : root.t("none")) }

    Item {
        id: board
        anchors.top: info.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; height: 858
        Rectangle { anchors.fill: parent; color: "white" }
        // revealed path dots
        Repeater {
            model: mz.revealed ? mz.path.length : 0
            Rectangle {
                readonly property int c: mz.path[index]
                x: (c % mz.gw) * mz.cs + mz.cs / 2 - width / 2
                y: Math.floor(c / mz.gw) * mz.cs + mz.cs / 2 - height / 2
                width: mz.cs * 0.22; height: width; radius: width / 2; color: root.blue
            }
        }
        Repeater {
            model: mz.gw * mz.gh
            Item {
                id: cell
                readonly property int cx: index % mz.gw
                readonly property int cy: Math.floor(index / mz.gw)
                readonly property int wv: mz.walls[index] || 0     // the grid can be a size ahead of the walls
                x: cx * mz.cs; y: cy * mz.cs; width: mz.cs; height: mz.cs
                Rectangle { visible: cell.cy === 0 || (cell.wv & 1) !== 0
                            x: -mz.wt / 2; y: -mz.wt / 2; width: mz.cs + mz.wt; height: mz.wt; color: "black" }
                Rectangle { visible: cell.cx === 0 || (cell.wv & 8) !== 0
                            x: -mz.wt / 2; y: -mz.wt / 2; width: mz.wt; height: mz.cs + mz.wt; color: "black" }
                Rectangle { visible: cell.cy === mz.gh - 1
                            x: -mz.wt / 2; y: mz.cs - mz.wt / 2; width: mz.cs + mz.wt; height: mz.wt; color: "black" }
                Rectangle { visible: cell.cx === mz.gw - 1
                            x: mz.cs - mz.wt / 2; y: -mz.wt / 2; width: mz.wt; height: mz.cs + mz.wt; color: "black" }
            }
        }
        // drawn route
        Repeater {
            model: Math.max(0, mz.trail.length - 1)
            Rectangle {
                readonly property int a: mz.trail[index]
                readonly property int b: mz.trail[index + 1]
                readonly property real lw: Math.max(6, mz.cs * 0.22)
                readonly property real ax: (a % mz.gw + 0.5) * mz.cs
                readonly property real ay: (Math.floor(a / mz.gw) + 0.5) * mz.cs
                readonly property real bx: (b % mz.gw + 0.5) * mz.cs
                readonly property real by: (Math.floor(b / mz.gw) + 0.5) * mz.cs
                x: Math.min(ax, bx) - lw / 2; y: Math.min(ay, by) - lw / 2
                width: Math.abs(ax - bx) + lw; height: Math.abs(ay - by) + lw
                radius: lw / 2; color: mz.done ? root.green : root.accent
            }
        }
        Rectangle { visible: mz.hintCell >= 0; x: (mz.hintCell % mz.gw) * mz.cs + 2; y: Math.floor(mz.hintCell / mz.gw) * mz.cs + 2
                    width: mz.cs - 4; height: mz.cs - 4; radius: 6; color: "transparent"; border.width: 6; border.color: "black" }
        // goal
        Rectangle { x: (mz.gw - 1) * mz.cs + mz.cs * 0.2; y: (mz.gh - 1) * mz.cs + mz.cs * 0.2
                    width: mz.cs * 0.6; height: width; radius: 6; color: root.green }
        // player
        Rectangle { x: (mz.pos % mz.gw) * mz.cs + mz.cs * 0.2; y: Math.floor(mz.pos / mz.gw) * mz.cs + mz.cs * 0.2
                    width: mz.cs * 0.6; height: width; radius: width / 2; color: root.accent; border.width: 3; border.color: "black"
                    visible: !mz.done || mz.pos !== mz.goal }
        MouseArea { anchors.fill: parent; preventStealing: true
                    onPressed: function (m) { mz.penDown(m.x, m.y) }
                    onPositionChanged: function (m) { mz.penMove(m.x, m.y) }
                    onReleased: mz.drawing = false }
    }
    Row { id: arrows; anchors.top: board.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { width: 274; label: root.t("‹ Undo"); dim: mz.done || mz.trail.length < 2; onClicked: mz.undoLine() }
        Btn { width: 274; label: root.t("Clear line"); dim: mz.done || mz.trail.length < 2; onClicked: mz.clearLine() }
        Btn { width: 274; label: root.t("Arrows"); filled: mz.arrowsOn; onClicked: mz.arrowsOn = !mz.arrowsOn } }
    Row { visible: mz.arrowsOn; anchors.top: btns.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        Repeater { model: [["↑", 0], ["→", 1], ["↓", 2], ["←", 3]]
            Btn { width: 150; label: modelData[0]; size: 44; dim: mz.done; onClicked: mz.go(modelData[1]) } } }
    Row { id: btns; anchors.top: arrows.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { width: mz.hintsOn ? 205 : 274; size: mz.hintsOn ? 26 : 32; label: root.t("Size: %1", mz.sizes[mz.level].n); onClicked: { mz.mk((mz.level + 1) % 3); mz.save() } }
        Btn { width: mz.hintsOn ? 205 : 274; size: mz.hintsOn ? 26 : 32; label: root.t("New maze"); filled: mz.done; onClicked: mz.mk(mz.level) }
        Btn { visible: mz.hintsOn; width: 205; size: 26; label: root.t("Hint"); dim: mz.done; onClicked: mz.giveHint() }
        Btn { width: mz.hintsOn ? 205 : 274; size: mz.hintsOn ? 26 : 32; label: mz.hintsOn ? root.t("Path") : root.t("Show path"); dim: mz.revealed || mz.done; onClicked: mz.reveal() } }
}

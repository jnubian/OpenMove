import QtQuick
import "BoxPusher.js" as L
Item {
    id: bp
    property int lv: 0
    property var lvl: L.parse(0)
    property var boxes: []
    property int player: 0
    property int moves: 0
    property int pushes: 0
    property var hist: []
    property bool won: false
    property bool picker: false
    property var best: ({})
    property int hints: 0
    property int hintBox: -1             // cell of the box to push, -1 = no hint shown
    property int hintTo: -1
    property string hintText: ""
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property int count: L.levels.length
    // boxes that can never reach a goal (dead square, or frozen in a block); none once solved
    readonly property var alive: L.aliveCells(lvl)
    readonly property var deadList: won ? [] : L.deadBoxes(lvl, boxes, alive)
    readonly property bool stuck: deadList.length > 0
    readonly property real cs: Math.min(858 / lvl.w, 760 / lvl.h, 104)
    function load() {
        try { var o = JSON.parse(sys.readData("boxpusher") || "null"); if (o) { best = o.best || {}; lv = Math.min(o.lv || 0, count - 1) } } catch (e) {}
        start(lv)
    }
    function save() { sys.writeData("boxpusher", JSON.stringify({ lv: lv, best: best })) }
    function clearHint() { hintBox = -1; hintTo = -1; hintText = "" }
    function giveHint() {
        if (won) return
        if (deadList.length) { hintBox = -1; hintText = root.t("No hint: a box is stuck. Undo or restart."); hintTimer.restart(); return }
        var h = L.hint(lvl, boxes, player)
        if (!h) { hintBox = -1; hintText = root.t("No hint: no safe push from here. Undo a move."); hintTimer.restart(); return }
        hintBox = h.box; hintTo = h.to
        var dir = h.dx > 0 ? "right" : h.dx < 0 ? "left" : h.dy > 0 ? "down" : "up"
        hintText = h.left > 0 ? (h.left === 1 ? root.t("Push the ringed box " + dir + " (1 push to finish)") : root.t("Push the ringed box " + dir + " (%1 pushes to finish)", h.left))
                              : root.t("Push the ringed box " + dir)
        // t: "Push the ringed box right"
        // t: "Push the ringed box left"
        // t: "Push the ringed box down"
        // t: "Push the ringed box up"
        // t: "Push the ringed box right (1 push to finish)"
        // t: "Push the ringed box left (1 push to finish)"
        // t: "Push the ringed box down (1 push to finish)"
        // t: "Push the ringed box up (1 push to finish)"
        // t: "Push the ringed box right (%1 pushes to finish)"
        // t: "Push the ringed box left (%1 pushes to finish)"
        // t: "Push the ringed box down (%1 pushes to finish)"
        // t: "Push the ringed box up (%1 pushes to finish)"
        hints++; hintTimer.restart()
    }
    function start(i) {
        clearHint(); hints = 0
        lv = i; lvl = L.parse(i); boxes = lvl.boxes.slice(); player = lvl.player
        moves = 0; pushes = 0; hist = []; won = false; picker = false; save()
    }
    function restart() { start(lv) }
    function move(dx, dy) {
        if (won || picker) return
        var x = player % lvl.w + dx, y = Math.floor(player / lvl.w) + dy
        if (x < 0 || y < 0 || x >= lvl.w || y >= lvl.h) return
        var t = y * lvl.w + x
        if (lvl.walls[t]) return
        var bi = boxes.indexOf(t), nb = boxes, push = 0
        if (bi >= 0) {
            var bx = x + dx, by = y + dy
            if (bx < 0 || by < 0 || bx >= lvl.w || by >= lvl.h) return
            var u = by * lvl.w + bx
            if (lvl.walls[u] || boxes.indexOf(u) >= 0) return
            nb = boxes.slice(); nb[bi] = u; push = 1
        }
        clearHint()
        var h = hist.slice(); h.push({ p: player, b: boxes, m: moves, s: pushes }); hist = h
        boxes = nb; player = t; moves++; pushes += push
        var done = true
        for (var i = 0; i < boxes.length; i++) if (!lvl.goals[boxes[i]]) done = false
        if (done) {
            won = true
            var bb = JSON.parse(JSON.stringify(best)), old = bb[lv]
            if (!old || moves < old.m) bb[lv] = { m: moves, s: pushes }
            best = bb; save()
        }
    }
    function undo() {
        if (!hist.length || won) return
        var e = hist[hist.length - 1]; hist = hist.slice(0, -1)
        player = e.p; boxes = e.b; moves = e.m; pushes = e.s; clearHint()
    }
    function solvedCount() { var c = 0; for (var k in best) c++; return c }
    Timer { id: hintTimer; interval: 8000; onTriggered: bp.clearHint() }
    Component.onCompleted: { load(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(giveHint) }

    AppHeader { id: hd; title: root.t("Box Pusher"); note: bp.stuck ? root.t("BOX STUCK") : bp.won && bp.hints > 0 ? root.t("SOLVED") + " · " + (bp.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", bp.hints)) : root.t("%1 / %2 SOLVED", bp.solvedCount(), bp.count) }
    Row { id: nav; anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 10; anchors.horizontalCenter: parent.horizontalCenter
        Btn { width: 130; height: 80; label: "‹"; size: 44; dim: bp.lv === 0; onClicked: if (bp.lv > 0) bp.start(bp.lv - 1) }
        Btn { width: 440; height: 80; size: 32; label: (bp.best[bp.lv] ? "✓ " : "") + root.t("Level %1 / %2", bp.lv + 1, bp.count); filled: bp.picker; onClicked: bp.picker = !bp.picker }
        Btn { width: 130; height: 80; label: "›"; size: 44; dim: bp.lv >= bp.count - 1; onClicked: if (bp.lv < bp.count - 1) bp.start(bp.lv + 1) } }
    Item {
        id: area; anchors.top: nav.bottom; anchors.topMargin: 10; width: 858; height: 780
        Item {
            id: board; visible: !bp.picker; anchors.centerIn: parent; width: bp.lvl.w * bp.cs; height: bp.lvl.h * bp.cs
            Repeater { model: bp.lvl.w * bp.lvl.h
                Rectangle {
                    readonly property bool wall: bp.lvl.walls[index]
                    x: (index % bp.lvl.w) * bp.cs; y: Math.floor(index / bp.lvl.w) * bp.cs; width: bp.cs; height: bp.cs
                    color: wall ? "#2b2b2b" : "#f3f3f3"; border.width: wall ? 0 : 1; border.color: "#ddd"
                    Rectangle { visible: !parent.wall && bp.lvl.goals[index]; anchors.centerIn: parent; width: bp.cs * 0.34; height: width; radius: width / 2; color: "white"; border.width: 5; border.color: root.accent }
                    Rectangle { visible: parent.wall; anchors.fill: parent; anchors.margins: 5; color: "#555"; radius: 3 }
                } }
            Repeater { model: bp.boxes.length
                Rectangle {
                    readonly property int pos: bp.boxes[index]
                    readonly property bool onGoal: bp.lvl.goals[pos] === true
                    x: (pos % bp.lvl.w) * bp.cs + 5; y: Math.floor(pos / bp.lvl.w) * bp.cs + 5; width: bp.cs - 10; height: bp.cs - 10; radius: 8
                    color: onGoal ? "#d6eedc" : "#fbe8bf"; border.width: 5; border.color: bp.deadList.indexOf(pos) >= 0 ? root.accent : onGoal ? root.green : root.amber
                    Rectangle { anchors.centerIn: parent; width: parent.width * 0.5; height: 4; color: parent.border.color; rotation: 45 }
                    Rectangle { anchors.centerIn: parent; width: parent.width * 0.5; height: 4; color: parent.border.color; rotation: -45 }
                } }
            Repeater { model: bp.hintBox >= 0 ? [bp.hintBox, bp.hintTo] : []
                Rectangle { x: (modelData % bp.lvl.w) * bp.cs + 2; y: Math.floor(modelData / bp.lvl.w) * bp.cs + 2; width: bp.cs - 4; height: bp.cs - 4
                            radius: 8; color: "transparent"; border.width: 6; border.color: "black" } }
            Rectangle { x: (bp.player % bp.lvl.w) * bp.cs + bp.cs * 0.14; y: Math.floor(bp.player / bp.lvl.w) * bp.cs + bp.cs * 0.14
                width: bp.cs * 0.72; height: width; radius: width / 2; color: root.blue; border.width: 4; border.color: "black"
                Rectangle { x: parent.width * 0.28; y: parent.height * 0.32; width: parent.width * 0.12; height: width; radius: width / 2; color: "white" }
                Rectangle { x: parent.width * 0.60; y: parent.height * 0.32; width: parent.width * 0.12; height: width; radius: width / 2; color: "white" } }
            MouseArea { anchors.fill: parent
                onClicked: function(m) {
                    var px = (bp.player % bp.lvl.w + 0.5) * bp.cs, py = (Math.floor(bp.player / bp.lvl.w) + 0.5) * bp.cs
                    var dx = m.x - px, dy = m.y - py
                    if (Math.abs(dx) > Math.abs(dy)) bp.move(dx > 0 ? 1 : -1, 0); else bp.move(0, dy > 0 ? 1 : -1)
                } }
        }
        Grid { visible: bp.picker; anchors.centerIn: parent; columns: 5; spacing: 12
            Repeater { model: bp.count
                Btn { width: 150; height: 120; size: 38; label: (index + 1) + (bp.best[index] ? " ✓" : ""); filled: index === bp.lv; onClicked: bp.start(index) } } }
    }
    Serif { id: st; anchors.top: area.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(34)
            color: bp.won ? root.green : bp.stuck ? root.accent : "#555"; font.weight: bp.won ? Font.DemiBold : Font.Normal
            width: 858; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            text: bp.hintText !== "" ? bp.hintText : bp.stuck ? root.t("A box is stuck. Undo or restart.") : bp.won ? (bp.best[bp.lv] && bp.best[bp.lv].m === bp.moves ? root.t("Solved in %1 moves (best)", bp.moves) : root.t("Solved in %1 moves", bp.moves)) + (bp.hints > 0 ? " · " + (bp.hints === 1 ? root.t("1 hint") : root.t("%1 hints", bp.hints)) : "") :
                  root.t("Moves %1 · Pushes %2", bp.moves, bp.pushes) + (bp.best[bp.lv] ? " · " + root.t("Best %1", bp.best[bp.lv].m) : "") }
    Item { anchors.top: st.bottom; anchors.topMargin: 8; anchors.bottom: parent.bottom; width: 858
        Item { id: pad; width: 3 * 112; height: 2 * 104; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
            Btn { x: 118; y: 0; width: 106; height: 98; label: "↑"; size: 44; onClicked: bp.move(0, -1) }
            Btn { x: 0; y: 104; width: 106; height: 98; label: "←"; size: 44; onClicked: bp.move(-1, 0) }
            Btn { x: 118; y: 104; width: 106; height: 98; label: "↓"; size: 44; onClicked: bp.move(0, 1) }
            Btn { x: 236; y: 104; width: 106; height: 98; label: "→"; size: 44; onClicked: bp.move(1, 0) } }
        Column { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 10
            Row { spacing: 10
                Btn { width: bp.hintsOn && !bp.won ? 215 : 440; height: 98; size: 32; label: bp.won ? (bp.lv < bp.count - 1 ? root.t("Next level ›") : root.t("All done!")) : root.t("Undo"); filled: bp.won
                      dim: !bp.won && !bp.hist.length; onClicked: bp.won ? (bp.lv < bp.count - 1 ? bp.start(bp.lv + 1) : bp.restart()) : bp.undo() }
                Btn { visible: bp.hintsOn && !bp.won; width: 215; height: 98; size: 32; label: root.t("Hint"); onClicked: bp.giveHint() } }
            NewBtn { width: 440; height: 98; size: 32; caption: root.t("Restart level"); filledWhen: bp.stuck; busy: false; onConfirmed: bp.restart() } }
    }
}

import QtQuick
import "SudokuPen.js" as Pen
import "Handwriting.js" as HW
// Pen overlay for a grid of cells. Put it AFTER the cells in the page so it sits on top. The pen (a real mouse)
// is taken here; a finger (a touch-synthesised mouse) falls through to the cells underneath, so finger play is unchanged.
// Strokes are collected per cell and recognised after a 600 ms pause or when the pen starts in another cell.
// While the pen is down the ink goes straight to the panel (sys.setPenEcho over this item's area).
//   mode "digit"  written(cell, 1-9)           scribble/strike-through: cleared(cell)   dot/tap: tapped(cell)
//   mode "letter" written(cell, "a"-"z")       scribble/strike-through or a left swipe: cleared(cell)   tap: tapped(cell)
//   mode "mark"   marked(cell, "dot"|"cross"|"fill")   a dot or tap / a line or X / a filled-in scribble
// Irregular layouts: set `locate` (function (x, y) -> { i, x, y, w, h } in this item's coordinates, or null) and, for the
// test hook, `rectOf` (function (i) -> same object).
// Settings: games.pen = false turns the pen off for every game.
Item {
    id: pc
    property int cellsX: 1
    property int cellsY: 1
    property real cellW: 100
    property real cellH: 100
    property real originX: 0
    property real originY: 0
    property string mode: "digit"
    property real classSize: Math.min(cellW, cellH)   // the "cell size" handed to the recognizer
    property real joinMargin: 0                       // letters: a stroke starting this close to the ink so far joins the same cell
    property bool active: true
    property var locate: null
    property var rectOf: null
    property var testPick: null                       // test hook: function () -> [cell, ...] (screenshots: "...#peninput")
    property string testChar: "7"
    readonly property bool on: active && root.setting("games.pen", true) !== false
    signal written(int cell, var value)
    signal cleared(int cell)
    signal marked(int cell, string kind)
    signal tapped(int cell)

    x: originX; y: originY; width: cellsX * cellW; height: cellsY * cellH; z: 50

    property var penStrokes: []
    property var penInfo: null

    function rect(i) {
        if (rectOf) return rectOf(i)
        var c = i % cellsX, r = Math.floor(i / cellsX)
        return { i: i, x: c * cellW, y: r * cellH, w: cellW, h: cellH }
    }
    function infoAt(x, y) {
        if (locate) return locate(x, y)
        var c = Math.floor(x / cellW), r = Math.floor(y / cellH)
        return c < 0 || r < 0 || c >= cellsX || r >= cellsY ? null : rect(r * cellsX + c)
    }
    property var echoRect: null                       // the area this overlay registered, so it only ever releases its own
    function releaseEcho() { if (echoRect) sys.releasePenEcho(echoRect[0], echoRect[1], echoRect[2], echoRect[3]); echoRect = null }
    function updatePenEcho() {
        releaseEcho()
        if (!on || width <= 0 || height <= 0) return
        var p = mapToItem(null, 0, 0)
        echoRect = [p.x, p.y, width, height]
        sys.setPenEcho(p.x, p.y, width, height)
    }
    onOnChanged: Qt.callLater(updatePenEcho)
    onWidthChanged: Qt.callLater(updatePenEcho)
    onHeightChanged: Qt.callLater(updatePenEcho)
    onXChanged: Qt.callLater(updatePenEcho)
    onYChanged: Qt.callLater(updatePenEcho)
    Component.onDestruction: releaseEcho()
    Component.onCompleted: {
        HW.attach(sys)                                   // load the user's own handwriting samples
        Qt.callLater(updatePenEcho)
        if (startPage.indexOf("#peninput") >= 0) Qt.callLater(runHook)
    }

    // ── recognition ──
    function inkBox(strokes) {
        var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9
        strokes.forEach(function (st) { st.forEach(function (p) { x0 = Math.min(x0, p.x); y0 = Math.min(y0, p.y); x1 = Math.max(x1, p.x); y1 = Math.max(y1, p.y) }) })
        return { x0: x0, y0: y0, x1: x1, y1: y1 }
    }
    function markKind(strokes, cs) {
        strokes = strokes.filter(function (s) { return s.length > 0 })
        if (!strokes.length) return ""
        var b = Pen.bbox(strokes), big = Math.max(b.w, b.h), diag = Math.hypot(b.w, b.h), rev = 0, total = 0
        strokes.forEach(function (s) { rev += Pen.reversals(s, 0.08 * cs); total += Pen.pathLen(s) })
        if (big < 0.3 * cs) return strokes.length === 1 ? "dot" : ""
        if ((rev >= 4 && total > 3 * diag) || total > 4.5 * diag) return "fill"
        return "cross"
    }
    function finishPen() {
        settle.stop()
        var info = penInfo, strokes = penStrokes
        penInfo = null; penStrokes = []
        if (!info || !strokes.length) return
        var b = inkBox(strokes)
        wipe.x = b.x0 - 8; wipe.y = b.y0 - 8; wipe.width = b.x1 - b.x0 + 16; wipe.height = b.y1 - b.y0 + 16
        wipe.visible = true; wipe.opacity = wipe.opacity === 1 ? 0.99 : 1   // a change in that area makes the scene graph redraw it (wipes the pen ink)
        var rel = strokes.map(function (st) { return st.map(function (p) { return { x: p.x - info.x, y: p.y - info.y } }) })
        root.touch()
        if (mode === "mark") {
            var k = markKind(rel, classSize)
            if (k) marked(info.i, k)
            return
        }
        var r = Pen.classify(rel, classSize)
        if (r.kind === "tap") tapped(info.i)
        else if (r.kind === "clear") cleared(info.i)
        else if (mode === "digit") { if (r.kind === "digit") written(info.i, r.v) }
        else {
            var h = HW.recognize(rel, classSize, false)
            if (h.ch === "\b") cleared(info.i)
            else if (h.ch.length === 1 && h.ch >= "a" && h.ch <= "z") written(info.i, h.ch)
        }
    }
    Timer { id: settle; interval: 600; onTriggered: pc.finishPen() }

    Rectangle {                                    // repaint where the ink was (the pen layer draws it straight to the panel)
        id: wipe
        color: "#01ffffff"; visible: false
    }
    MouseArea {
        anchors.fill: parent
        enabled: pc.on
        preventStealing: true
        onPressed: (m) => {
            if (m.source !== Qt.MouseEventNotSynthesized) { m.accepted = false; return }
            var info = pc.infoAt(m.x, m.y)
            if (!info) { m.accepted = false; return }
            settle.stop()
            if (pc.penInfo && info.i !== pc.penInfo.i) {
                var b = pc.inkBox(pc.penStrokes), j = pc.joinMargin
                var near = j > 0 && m.x >= b.x0 - j && m.x <= b.x1 + j && m.y >= b.y0 - j && m.y <= b.y1 + j
                if (near) info = pc.penInfo; else pc.finishPen()
            }
            pc.penInfo = info
            var a = pc.penStrokes.slice(); a.push([{ x: m.x, y: m.y }]); pc.penStrokes = a
        }
        onPositionChanged: (m) => {
            var a = pc.penStrokes
            if (!a.length) return
            a[a.length - 1].push({ x: m.x, y: m.y })
        }
        onReleased: settle.restart()
        onCanceled: settle.restart()
    }

    // ── screenshot test hook ──
    function feed(i, strokes) { penInfo = rect(i); penStrokes = strokes; finishPen() }
    function glyph(i, ch) {                        // the recognizer's own template for ch, drawn in cell i
        var r = rect(i), s = Math.min(r.h * 0.6, r.w * 1.4), out = []
        for (var k = 0; k < HW.DEFS.length; k++) if (HW.DEFS[k][0] === ch) {
            HW.DEFS[k][1].forEach(function (st) {
                out.push(st.map(function (p) { return { x: r.x + r.w / 2 - 0.3 * s + p[0] * s, y: r.y + r.h / 2 - 0.5 * s + p[1] * s } })) })
            break
        }
        return out
    }
    function runHook() {
        var cells = testPick ? testPick() : [0]
        if (!cells.length) return
        if (mode === "mark") {
            cells.slice(0, 3).forEach(function (c, n) {
                var r = rect(c), w = r.w, h = r.h, st
                if (n === 0) st = [[{ x: r.x + w * 0.2, y: r.y + h * 0.2 }, { x: r.x + w * 0.8, y: r.y + h * 0.8 }], [{ x: r.x + w * 0.8, y: r.y + h * 0.2 }, { x: r.x + w * 0.2, y: r.y + h * 0.8 }]]   // cross
                else if (n === 1) { var z = []; for (var q = 0; q < 14; q++) z.push({ x: r.x + w * (q % 2 ? 0.8 : 0.2), y: r.y + h * (0.15 + q * 0.055) }); st = [z] }               // fill scribble
                else st = [[{ x: r.x + w / 2, y: r.y + h / 2 }]]                                                                                                                    // dot
                feed(c, st)
            })
        } else feed(cells[0], glyph(cells[0], testChar))
    }
}

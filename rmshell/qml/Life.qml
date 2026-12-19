import QtQuick
import "LifeCore.js" as Core
Item {
    id: lf
    readonly property int cs: 19
    property var g: Core.empty()
    property int gen: 0
    property bool running: false
    property int paintVal: 1
    property int alive: Core.count(g)
    function load(a) { g = a; gen = 0; running = false }
    function doStep() { g = Core.step(g); gen++ ; if (alive === 0) running = false }
    onGChanged: cv.requestPaint()
    function cellAt(mx, my) {
        var c = Math.floor(mx / cs), r = Math.floor(my / cs)
        return (c < 0 || c >= Core.COLS || r < 0 || r >= Core.ROWS) ? -1 : r * Core.COLS + c
    }
    function setCell(i, v) { if (i < 0 || g[i] === v) return; var a = g.slice(); a[i] = v; g = a }
    Timer { interval: 1000; repeat: true; running: lf.running; onTriggered: lf.doStep() }
    AppHeader { id: hd; title: root.t("Life"); note: root.t("GEN %1 · %2 ALIVE", lf.gen, lf.alive) }
    Rectangle {
        id: board; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
        width: lf.cs * Core.COLS; height: lf.cs * Core.ROWS; color: "white"; border.width: 2; border.color: "black"
        Canvas {
            id: cv; anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d"), s = lf.cs
                ctx.fillStyle = "#ffffff"; ctx.fillRect(0, 0, width, height)
                ctx.fillStyle = "#b4b4b4"
                for (var i = 1; i < Core.COLS; i++) ctx.fillRect(i * s, 0, 1, height)
                for (var j = 1; j < Core.ROWS; j++) ctx.fillRect(0, j * s, width, 1)
                ctx.fillStyle = "#000000"
                var g = lf.g
                for (var k = 0; k < g.length; k++) if (g[k]) ctx.fillRect((k % Core.COLS) * s + 1, Math.floor(k / Core.COLS) * s + 1, s - 1, s - 1)
            }
        }
        MouseArea {
            anchors.fill: parent
            onPressed: function(m) { var i = lf.cellAt(m.x, m.y); if (i >= 0) { lf.paintVal = lf.g[i] ? 0 : 1; lf.setCell(i, lf.paintVal) } }
            onPositionChanged: function(m) { lf.setCell(lf.cellAt(m.x, m.y), lf.paintVal) }
        }
    }
    Column {
        anchors.top: board.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
        Row { spacing: 8
            Btn { width: 207; label: lf.running ? root.t("Pause") : root.t("Run##life"); filled: lf.running; onClicked: lf.running = !lf.running }
            Btn { width: 207; label: root.t("Step"); dim: lf.running; onClicked: if (!lf.running) lf.doStep() }
            Btn { width: 207; label: root.t("Clear"); onClicked: lf.load(Core.empty()) }
            Btn { width: 207; label: root.t("Random"); onClicked: lf.load(Core.random()) }
        }
        Row { spacing: 8
            Btn { width: 274; label: root.t("Glider"); onClicked: lf.load(Core.glider()) }
            Btn { width: 274; label: root.t("Pulsar"); onClicked: lf.load(Core.pulsar()) }
            Btn { width: 274; label: root.t("Gosper gun"); onClicked: lf.load(Core.gun()) }
        }
    }
}

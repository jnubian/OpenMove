import QtQuick
import "EightQueens.js" as Q
Item {
    id: eq
    property int n: 8
    property var qs: []                  // placed queens (cell indices)
    property int hintCell: -1
    property int hints: 0
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property var found: ({})             // n -> list of solution signatures already found
    property string msg: root.t("Place %1 queens so none can attack another", n)
    readonly property real cs: 858 / n
    readonly property var bad: Q.badCells(n, qs)
    readonly property bool solved: qs.length === n && bad.length === 0
    readonly property int foundCount: found[n] ? found[n].length : 0

    function save() { sys.writeData("eightqueens", JSON.stringify({ n: n, found: found })) }
    function setSize(v) { n = v; qs = []; hintCell = -1; hints = 0; msg = root.t("Place %1 queens so none can attack another", v) }
    function clearAll() { qs = []; hintCell = -1; hints = 0; msg = root.t("Board cleared") }
    function undo() { if (qs.length) { qs = qs.slice(0, qs.length - 1); hintCell = -1 } }
    function check() {
        if (!solved) return
        var sig = Q.signature(n, qs)
        var list = found[n] ? found[n].slice() : []
        if (list.indexOf(sig) >= 0) {
            msg = root.t("Solved again. Solutions found: %1 of %2", list.length, Q.TOTAL[n])
            return
        }
        list.push(sig)
        var f = {}
        for (var k in found) f[k] = found[k]
        f[n] = list
        found = f
        save()
        msg = root.t("Solved! New solution %1 of %2", list.length, Q.TOTAL[n])
    }
    function tap(i) {
        var at = qs.indexOf(i)
        hintCell = -1
        if (at >= 0) {
            qs = qs.filter(function (q) { return q !== i })
            msg = root.t("Queen removed")
            return
        }
        if (qs.length >= n) { msg = root.t("All %1 queens are placed. Remove one to move it", n); return }
        qs = qs.concat([i])
        if (solved) check()
        else if (bad.length > 0) msg = root.t("Red queens attack each other")
        else msg = root.t("%1 more to place", n - qs.length)
    }
    function giveHint() {
        if (solved || qs.length >= n) return
        if (bad.length > 0) { msg = root.t("No hint: remove the red queens first"); return }
        var h = Q.hint(n, qs)
        if (!h) { msg = root.t("No hint: these queens cannot be completed. Undo one."); return }
        hintCell = h.cell; hints++; hintTimer.restart()
        msg = h.forced ? root.t("Row %1 has one safe square left: the ringed one", h.row + 1)
                       : root.t("A queen fits on the ringed square in row %1", h.row + 1)
    }

    Timer { id: hintTimer; interval: 8000; onTriggered: eq.hintCell = -1 }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(function() { tap(0); giveHint() })
        try {
            var d = JSON.parse(sys.readData("eightqueens") || "{}")
            if (d.found) found = d.found
            if (d.n >= 4 && d.n <= 10) n = d.n
        } catch (e) {}
    }

    AppHeader { id: hd; title: root.t("Eight Queens"); note: eq.solved && eq.hints > 0 ? (eq.hints === 1 ? root.t("%1×%2 · %3 OF %4 · 1 HINT", n, n, eq.foundCount, Q.TOTAL[n]) : root.t("%1×%2 · %3 OF %4 · %5 HINTS", n, n, eq.foundCount, Q.TOTAL[n], eq.hints)) : root.t("%1×%2 · %3 OF %4", n, n, eq.foundCount, Q.TOTAL[n]) }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
            color: eq.solved ? root.green : eq.bad.length > 0 ? root.accent : "black"
            text: eq.msg }
    Serif { id: info; anchors.top: st.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(28); color: "#444"
            text: root.t("Queens %1 of %2   ·   Attacks %3", eq.qs.length, eq.n, eq.bad.length) }

    Item {
        id: board
        anchors.top: info.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; height: 858
        Repeater {
            model: eq.n * eq.n
            Rectangle {
                id: sq
                readonly property bool queen: eq.qs.indexOf(index) >= 0
                readonly property bool attacked: eq.bad.indexOf(index) >= 0
                x: (index % eq.n) * eq.cs; y: Math.floor(index / eq.n) * eq.cs; width: eq.cs; height: eq.cs
                color: attacked ? "#f7d0d2" : ((index % eq.n + Math.floor(index / eq.n)) % 2 === 0 ? "white" : "#e2e2e2")
                border.width: eq.hintCell === index ? 6 : 1
                border.color: eq.hintCell === index ? "black" : "#888"
                Text { anchors.centerIn: parent; visible: sq.queen
                       text: "♛"; font.family: "Noto Sans"; font.pixelSize: eq.cs * 0.74
                       color: sq.attacked ? root.accent : "black" }
                MouseArea { anchors.fill: parent; onClicked: eq.tap(index) }
            }
        }
    }
    Row { id: r1; anchors.top: board.bottom; anchors.topMargin: 22; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { visible: eq.hintsOn; width: 274; label: root.t("Hint"); dim: eq.solved; onClicked: eq.giveHint() }
        Btn { width: eq.hintsOn ? 274 : 417; label: root.t("‹ Undo"); dim: eq.qs.length === 0; onClicked: eq.undo() }
        Btn { width: eq.hintsOn ? 274 : 417; label: root.t("Clear"); dim: eq.qs.length === 0; onClicked: eq.clearAll() } }
    Btn { anchors.top: r1.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; width: 858
          label: root.t("Board %1×%2  (tap to change size)", eq.n, eq.n); onClicked: eq.setSize(eq.n >= 10 ? 4 : eq.n + 1) }
}

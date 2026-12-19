import QtQuick
import "HintsLogic.js" as HL
import "LightUpLib.js" as L
Item {
    id: lw
    property int n: 7
    property var black: []
    property var num: []
    property var solV: []
    property var st: []              // per cell: 0 empty, 1 bulb, 2 dot (known dark)
    property var res: ({})
    property string msg: ""
    property bool solved: false
    property bool showErr: true
    readonly property bool msgProgress: /Fill every square|still dark|needs more bulbs/.test(msg)     // not a mistake
    readonly property string shownMsg: solved || msgProgress || showErr ? msg : "Keep going"      // hide mistakes when Mistakes is off
    property real startT: 0
    property var rec: ({})
    readonly property var sizes: [5, 7, 9]
    readonly property int cs: Math.floor(846 / n)
    readonly property int ox: Math.floor((858 - cs * n) / 2)
    readonly property int oy: 250

    property var hintCells: []
    property var hintRefs: []
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintCells = []; hintRefs = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        var h = HL.lightUp(lw.n, lw.black, lw.num, lw.st, lw.solV, lw.res.bad)
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintRefs = h.refs || []; hintText = h.text
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: lw.clearHint() }
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    onStChanged: clearHint()
    function save() { sys.writeData("lightup", JSON.stringify(rec)) }
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function bulbArr() { var a = []; for (var i = 0; i < n * n; i++) a.push(st[i] === 1 ? 1 : 0); return a }
    function refresh() {
        var r = L.check(n, black, num, bulbArr())
        res = r
        if (r.ok && !solved) finish()
        msg = solved ? "Solved in " + secText(Math.round((Date.now() - startT) / 1000)) + "!" : (r.msg || "Keep going")
        // t: "Solved in %1!"
        // t: "Keep going"
    }
    function finish() {
        solved = true
        var secs = Math.max(1, Math.round((Date.now() - startT) / 1000))
        var r = rec[n] || { solved: 0, best: 0 }
        r = { solved: r.solved + 1, best: (!r.best || secs < r.best) ? secs : r.best }
        var z = {}
        for (var k in rec) z[k] = rec[k]
        z[n] = r
        rec = z
        save()
    }
    function newPuzzle() {
        var p = L.generate(n)
        black = p.black; num = p.num; solV = p.bulb; hints = 0; clearHint()
        st = L.zeros(n * n)
        solved = false
        startT = Date.now()
        refresh()
    }
    function setSize() { n = sizes[(sizes.indexOf(n) + 1) % sizes.length]; newPuzzle() }
    function tap(i) {
        if (solved || black[i]) return
        var a = st.slice()
        a[i] = (a[i] + 1) % 3
        st = a
        refresh()
    }
    Component.onCompleted: {
        try { rec = JSON.parse(sys.readData("lightup") || "{}") } catch (e) { rec = {} }
        newPuzzle()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)
    }

    AppHeader {
        id: hd; title: root.t("Light Up")
        note: (lw.solved && lw.hints ? (lw.hints > 1 ? root.t("%1 HINTS · ", lw.hints) : root.t("1 HINT · ")) : "") + root.t("BEST %1", rec[lw.n] ? lw.secText(rec[lw.n].best) : "–")
    }
    Serif {
        id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22
        font.pixelSize: root.fs(34); color: lw.solved ? root.green : lw.hintText ? "black" : (lw.msgProgress || lw.shownMsg === "Keep going" ? "#777" : root.accent)
        text: root.t(lw.hintText ? lw.hintText : lw.shownMsg)
        // hint texts from HintsLogic.lightUp (a shared library):
        // t: "This wall has too many bulbs. Clear one beside it"
        // t: "These bulbs shine on each other. Clear one"
        // t: "Following the clues, a bulb must go here"
        // t: "The %1 needs 1 more bulb and has just 1 free square beside it"
        // t: "The %1 needs 1 more bulb and has just %2 free squares beside it"
        // t: "The %1 needs %2 more bulbs and has just 1 free square beside it"
        // t: "The %1 needs %2 more bulbs and has just %3 free squares beside it"
        // t: "Only one square can light this dark square: a bulb goes there"
        // t: "No sure move. A bulb may be misplaced: try removing the last one"
        // t: "Reveal: a bulb goes here"
        // t: "No hint: nothing is left to place"
    }
    Serif {
        anchors.top: sub.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
        font.pixelSize: root.fs(26); color: "#777"
        text: root.t("Bulbs light their row and column until a wall. Tap: bulb → dot → empty.")
    }
    Item {
        id: board
        x: lw.ox; y: lw.oy; width: lw.cs * lw.n; height: lw.cs * lw.n
        Repeater {
            model: lw.n * lw.n
            Rectangle {
                readonly property bool wall: (lw.black[index] || 0) === 1
                readonly property int nv: lw.num[index] !== undefined ? lw.num[index] : -1
                readonly property bool isBulb: (lw.st[index] || 0) === 1
                readonly property bool err: lw.showErr && ((lw.res.bad && lw.res.bad[index]) || 0) === 1
                readonly property bool lit: ((lw.res.lit && lw.res.lit[index]) || 0) === 1
                x: (index % lw.n) * lw.cs; y: Math.floor(index / lw.n) * lw.cs
                width: lw.cs; height: lw.cs
                color: wall ? (nv >= 0 ? (err ? root.accent : (lw.res.numDone && lw.res.numDone[index] ? root.green : "black")) : "black")
                            : (lit ? "#fbe8bf" : "white")
                border.width: wall ? 2 : (err ? 8 : 2)
                border.color: err ? root.accent : "#777"
                Text {
                    visible: parent.wall && parent.nv >= 0
                    anchors.centerIn: parent; text: parent.nv
                    font.family: root.sans; font.pixelSize: root.fs(Math.floor(lw.cs * 0.55)); font.weight: Font.Bold
                    color: "white"
                }
                Rectangle {
                    visible: parent.isBulb
                    anchors.centerIn: parent
                    width: lw.cs * 0.56; height: width; radius: width / 2
                    color: root.amber; border.width: 4; border.color: parent.err ? root.accent : "black"
                }
                Rectangle {
                    visible: (lw.st[index] || 0) === 2
                    anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: "#777"
                }
                MouseArea { anchors.fill: parent; onClicked: lw.tap(index) }
            Rectangle { visible: lw.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 8; border.color: "black" }
            Rectangle { visible: lw.hintRefs.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 5; border.color: root.blue }
            }
        }
        PenCells { mode: "mark"; cellsX: lw.n; cellsY: lw.n; cellW: lw.cs; cellH: lw.cs
                   testPick: function () { var o = []; for (var i = 0; i < lw.n * lw.n && o.length < 3; i++) if (!lw.black[i]) o.push(i); return o }
                   onMarked: (c, kind) => {                // bulb (dot or scribble), cross = known dark dot; the same mark again clears
                       if (lw.solved || lw.black[c]) return
                       var want = kind === "cross" ? 2 : 1, a = lw.st.slice(); a[c] = a[c] === want ? 0 : want; lw.st = a; lw.refresh() } }
    }
    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        Btn { width: 207; label: root.t("New puzzle"); size: 24; filled: lw.solved; onClicked: lw.newPuzzle() }
        Btn { width: 207; label: lw.n + " × " + lw.n; size: 24; onClicked: lw.setSize() }
        Btn { width: 207; label: lw.showErr ? root.t("Mistakes: on") : root.t("Mistakes: off"); size: 24; onClicked: lw.showErr = !lw.showErr }
        Btn { width: 207; label: root.t("Hint"); size: 24; visible: lw.hintOn && !lw.solved; onClicked: lw.showHint() }
    }
}

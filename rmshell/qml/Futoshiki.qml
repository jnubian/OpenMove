import QtQuick
import "FutoshikiLib.js" as L
import "HintsGrid.js" as HG
Item {
    id: fw
    readonly property int n: 5
    readonly property int cs: 128
    readonly property int gs: 45
    readonly property int ox: 19
    readonly property int oy: 250
    property var givens: []
    property var hRel: []
    property var vRel: []
    property var vals: []            // current values (givens included)
    property var solV: []
    property var hintCells: []
    property var hintRefs: []
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintCells = []; hintRefs = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        var h = HG.futoshiki(fw.n, fw.givens, fw.hRel, fw.vRel, fw.vals, fw.solV, fw.sel)
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintRefs = h.refs || []; hintText = h.text      // English, shown through root.t
        // HintsGrid.js latinHint / futoshiki:
        // t: "Only %1 fits here: %2"  // t: "This %1 is wrong. Only %2 fits here: %3"  // t: "its row, column and the signs next to it rule out the rest"
        // t: "Only this square in its %1 can be %2: the others are blocked"  // t: "This %1 is wrong. Only this square in its %2 can be %3: the others are blocked"
        // t: "row"  // t: "column"  // t: "This %1 is wrong. Clear it and try again"  // t: "Reveal: this square is %1"  // t: "No hint: nothing is left to fill"
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: fw.clearHint() }
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    onValsChanged: clearHint()
    onSelChanged: clearHint()
    property var bad: []
    property int sel: -1
    property string msg: ""
    property bool solved: false
    property bool showErr: true
    readonly property bool msgProgress: /Fill every square|still dark|needs more bulbs/.test(msg)     // not a mistake
    readonly property string shownMsg: solved || msgProgress || showErr ? msg : "Keep going"      // hide mistakes when Mistakes is off
    property real startT: 0
    property var rec: ({})

    function save() { sys.writeData("futoshiki", JSON.stringify(rec)) }
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function refresh() {
        var r = L.check(n, givens, hRel, vRel, vals)
        bad = r.bad
        if (r.ok && !solved) finish()
        // t: "Solved in %1!"  // t: "Keep going"  // t: "A number repeats in a row or column"  // t: "A < or > sign is broken"  // t: "Fill every square"
        msg = solved ? "Solved in " + secText(Math.round((Date.now() - startT) / 1000)) + "!" : (r.msg || "Keep going")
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
        givens = p.givens; hRel = p.H; vRel = p.V; solV = p.sol; hints = 0; clearHint()
        var v = []
        for (var i = 0; i < n * n; i++) v.push(p.givens[i] ? p.givens[i] : 0)
        vals = v
        sel = -1
        solved = false
        startT = Date.now()
        refresh()
    }
    function tap(i) {
        if (solved) return
        sel = givens[i] ? -1 : (sel === i ? -1 : i)
    }
    function enter(d) {
        if (solved || sel < 0 || givens[sel]) return
        var v = vals.slice()
        v[sel] = d
        vals = v
        refresh()
    }
    Component.onCompleted: {
        try { rec = JSON.parse(sys.readData("futoshiki") || "{}") } catch (e) { rec = {} }
        newPuzzle()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)
    }

    AppHeader {
        id: hd; title: root.t("Futoshiki")
        note: (fw.solved && fw.hints ? (fw.hints > 1 ? root.t("%1 HINTS", fw.hints) : root.t("1 HINT")) + " · " : "") + root.t("SOLVED %1", rec[fw.n] ? rec[fw.n].solved : 0)
    }
    Serif {
        id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22
        font.pixelSize: root.fs(34); color: fw.solved ? root.green : fw.hintText ? "black" : (fw.msgProgress || fw.shownMsg === "Keep going" ? "#777" : root.accent)
        text: fw.hintText ? root.t(fw.hintText) : root.t(fw.shownMsg)
    }
    Serif {
        anchors.top: sub.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
        font.pixelSize: root.fs(26); color: "#777"
        text: root.t("Each row and column holds 1–5 once. Signs point to the smaller square.")
    }
    // squares
    Repeater {
        model: fw.n * fw.n
        Rectangle {
            readonly property int r: Math.floor(index / fw.n)
            readonly property int c: index % fw.n
            readonly property bool locked: (fw.givens[index] || 0) > 0
            readonly property bool err: fw.showErr && ((fw.bad[index] || 0) === 1)
            x: fw.ox + c * (fw.cs + fw.gs); y: fw.oy + r * (fw.cs + fw.gs)
            width: fw.cs; height: fw.cs
            color: locked ? "#e6e6e6" : (fw.sel === index ? "#cfe0f7" : "white")
            border.width: err ? 8 : (fw.sel === index ? 6 : 2)
            border.color: err ? root.accent : (fw.sel === index ? root.blue : "#333")
            Text {
                anchors.centerIn: parent
                text: (fw.vals[index] || 0) > 0 ? fw.vals[index] : ""
                font.family: root.sans; font.pixelSize: root.fs(84); font.weight: parent.locked ? Font.Bold : Font.Normal
                color: parent.err ? root.accent : (parent.locked ? "black" : root.blue)
            }
            MouseArea { anchors.fill: parent; onClicked: fw.tap(index) }
                Rectangle { visible: fw.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 8; border.color: "black" }
        }
    }
    PenCells { cellsX: fw.n; cellsY: fw.n; cellW: fw.cs + fw.gs; cellH: fw.cs + fw.gs; originX: fw.ox; originY: fw.oy; testChar: "4"
               testPick: function () { for (var i = 0; i < fw.n * fw.n; i++) if (!fw.givens[i]) return [i]; return [] }
               onTapped: (c) => { if (!fw.solved && !fw.givens[c]) fw.sel = c }
               onWritten: (c, v) => { if (v <= fw.n && !fw.givens[c]) { fw.sel = c; fw.enter(v) } }
               onCleared: (c) => { if (!fw.givens[c]) { fw.sel = c; fw.enter(0) } } }
    // horizontal signs between (r,c) and (r,c+1)
    Repeater {
        model: fw.n * (fw.n - 1)
        Text {
            readonly property int r: Math.floor(index / (fw.n - 1))
            readonly property int c: index % (fw.n - 1)
            readonly property int rel: fw.hRel[index] || 0
            x: fw.ox + c * (fw.cs + fw.gs) + fw.cs; y: fw.oy + r * (fw.cs + fw.gs); width: fw.gs; height: fw.cs
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.family: root.sans; font.pixelSize: root.fs(56); font.weight: Font.Bold; color: "black"
            text: rel === 1 ? "<" : (rel === 2 ? ">" : "")
        }
    }
    // vertical signs between (r,c) and (r+1,c)
    Repeater {
        model: (fw.n - 1) * fw.n
        Text {
            readonly property int r: Math.floor(index / fw.n)
            readonly property int c: index % fw.n
            readonly property int rel: fw.vRel[r * fw.n + c] || 0
            x: fw.ox + c * (fw.cs + fw.gs) + (fw.cs - fw.gs) / 2; y: fw.oy + r * (fw.cs + fw.gs) + fw.cs; width: fw.gs; height: fw.gs
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.family: "Noto Sans"; font.pixelSize: 48; font.weight: Font.Bold; color: "black"
            text: rel === 1 ? "∧" : (rel === 2 ? "∨" : "")
        }
    }
    // digit pad
    Row {
        y: 1110; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
        Repeater {
            model: fw.n + 1
            Rectangle {
                width: 130; height: 100; radius: 14
                color: fw.sel >= 0 ? "white" : "#f2f2f2"
                border.width: 3; border.color: fw.sel >= 0 ? "black" : "#bbb"
                readonly property int digit: index + 1 <= fw.n ? index + 1 : 0
                Text {
                    anchors.centerIn: parent
                    text: parent.digit > 0 ? parent.digit : root.t("clear")
                    font.family: root.sans; font.pixelSize: root.fs(parent.digit > 0 ? 56 : 30); font.weight: Font.DemiBold
                    color: fw.sel >= 0 ? "black" : "#aaa"
                }
                MouseArea { anchors.fill: parent; onClicked: fw.enter(parent.digit) }
            }
        }
    }
    Row {
        anchors.bottom: parent.bottom; width: 858; spacing: 12
        Btn { width: 280; label: root.t("New puzzle"); filled: fw.solved; onClicked: fw.newPuzzle() }
        Btn { width: 280; label: fw.showErr ? root.t("Mistakes: on") : root.t("Mistakes: off"); size: 28; onClicked: fw.showErr = !fw.showErr }
        Btn { width: 262; label: root.t("Hint"); visible: fw.hintOn && !fw.solved; onClicked: fw.showHint() }
    }
}

import QtQuick
import "SkyscrapersLib.js" as L
import "HintsGrid.js" as HG
Item {
    id: kw
    property int n: 5
    property var clues: []
    property var vals: []
    property var solV: []
    property var hintCells: []
    property var hintRefs: []
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintCells = []; hintRefs = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        if (building) return
        var h = HG.skyscrapers(kw.n, kw.clues, kw.vals, kw.solV, kw.sel)
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintRefs = h.refs || []; hintText = h.text      // English, shown through root.t
        // HintsGrid.js latinHint / skyscrapers:
        // t: "Only %1 fits here: %2"  // t: "This %1 is wrong. Only %2 fits here: %3"  // t: "its row, column and the clues rule out the rest"
        // t: "Only this square in its %1 can be %2: the others are blocked"  // t: "This %1 is wrong. Only this square in its %2 can be %3: the others are blocked"
        // t: "row"  // t: "column"  // t: "This %1 is wrong. Clear it and try again"  // t: "Reveal: this square is %1"  // t: "No hint: nothing is left to fill"
        // t: "A clue of 1 means the tallest tower, %1, stands first: it goes here"  // t: "This %1 is wrong. A clue of 1 means the tallest tower, %2, stands first: it goes here"
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: kw.clearHint() }
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    onValsChanged: clearHint()
    onSelChanged: clearHint()
    property var bad: []
    property int sel: -1
    property string msg: ""
    property bool solved: false
    property bool showErr: true
    property real startT: 0
    property var rec: ({})
    readonly property var sizes: [4, 5, 6]
    readonly property int cs: Math.floor(678 / n)
    readonly property int x0: Math.floor((858 - cs * n) / 2)
    readonly property int y0: 330

    function save() { sys.writeData("skyscrapers", JSON.stringify(rec)) }
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function refresh() {
        var r = L.check(n, clues, vals)
        bad = r.bad
        if (r.ok && !solved) finish()
        // t: "Solved in %1!"  // t: "Keep going"  // t: "Building…"  // t: "A height repeats in a row or column"  // t: "A full row or column breaks its clue"  // t: "Fill every block"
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
    property bool building: false
    Timer { id: buildT; interval: 40; onTriggered: kw.build() }
    function newPuzzle() {
        if (building) return
        building = true; clearHint(); sel = -1; msg = "Building…"
        buildT.restart()
    }
    function build() {
        var p = L.generate(n)
        building = false
        clues = p.clues; solV = p.sol; hints = 0; clearHint()
        vals = L.zeros(n * n)
        sel = -1
        solved = false
        startT = Date.now()
        refresh()
        if (pendingHint) { pendingHint = false; showHint() }
    }
    property bool pendingHint: false
    function setSize() { if (building) return; n = sizes[(sizes.indexOf(n) + 1) % sizes.length]; newPuzzle() }
    function tap(i) {
        if (solved || building) return
        sel = sel === i ? -1 : i
    }
    function enter(d) {
        if (solved || building || sel < 0) return
        var v = vals.slice()
        v[sel] = d
        vals = v
        refresh()
    }
    Component.onCompleted: {
        try { rec = JSON.parse(sys.readData("skyscrapers") || "{}") } catch (e) { rec = {} }
        newPuzzle()
        if (startPage.indexOf("#hint") >= 0) pendingHint = true
    }

    AppHeader {
        id: hd; title: root.t("Skyscrapers")
        note: (kw.solved && kw.hints ? (kw.hints > 1 ? root.t("%1 HINTS", kw.hints) : root.t("1 HINT")) + " · " : "") + root.t("SOLVED %1", rec[kw.n] ? rec[kw.n].solved : 0)
    }
    Serif {
        id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22
        font.pixelSize: root.fs(34); color: kw.solved ? root.green : kw.hintText ? "black" : (kw.msg === "Keep going" || kw.msg === "Building…" || kw.msg === "Fill every block" ? "#777" : root.accent)
        text: kw.hintText ? root.t(kw.hintText) : root.t(kw.msg)
    }
    Serif {
        anchors.top: sub.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
        font.pixelSize: root.fs(26); color: "#777"
        text: root.t("Heights 1–%1 in each row and column. Clues count visible towers.", kw.n)
    }
    // clues on the top edge (top to bottom visibility) and bottom edge
    Repeater {
        model: kw.n * 2
        Text {
            readonly property bool isTop: index < kw.n
            readonly property int k: isTop ? index : index - kw.n
            x: kw.x0 + k * kw.cs; width: kw.cs
            y: isTop ? kw.y0 - 84 : kw.y0 + kw.cs * kw.n + 8; height: 76
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.family: root.sans; font.pixelSize: root.fs(52); font.weight: Font.Bold; color: "black"
            text: (kw.clues[isTop ? k : kw.n + k] || "") + ""
        }
    }
    // clues on the left and right edges
    Repeater {
        model: kw.n * 2
        Text {
            readonly property bool isLeft: index < kw.n
            readonly property int k: isLeft ? index : index - kw.n
            x: isLeft ? kw.x0 - 84 : kw.x0 + kw.cs * kw.n + 8; width: 76
            y: kw.y0 + k * kw.cs; height: kw.cs
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.family: root.sans; font.pixelSize: root.fs(52); font.weight: Font.Bold; color: "black"
            text: (kw.clues[isLeft ? 2 * kw.n + k : 3 * kw.n + k] || "") + ""
        }
    }
    Item {
        id: board
        x: kw.x0; y: kw.y0; width: kw.cs * kw.n; height: kw.cs * kw.n
        Repeater {
            model: kw.n * kw.n
            Rectangle {
                readonly property bool err: kw.showErr && ((kw.bad[index] || 0) === 1)
                x: (index % kw.n) * kw.cs; y: Math.floor(index / kw.n) * kw.cs
                width: kw.cs; height: kw.cs
                color: kw.sel === index ? "#cfe0f7" : "white"
                border.width: err ? 8 : (kw.sel === index ? 6 : 2)
                border.color: err ? root.accent : (kw.sel === index ? root.blue : "#333")
                Text {
                    anchors.centerIn: parent
                    text: (kw.vals[index] || 0) > 0 ? kw.vals[index] : ""
                    font.family: root.sans; font.pixelSize: root.fs(Math.floor(kw.cs * 0.6)); font.weight: Font.Bold
                    color: parent.err ? root.accent : root.blue
                }
                MouseArea { anchors.fill: parent; onClicked: kw.tap(index) }
                    Rectangle { visible: kw.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 8; border.color: "black" }
            }
        }
    }
    PenCells { cellsX: kw.n; cellsY: kw.n; cellW: kw.cs; cellH: kw.cs; originX: kw.x0; originY: kw.y0; testChar: "3"
               testPick: function () { for (var i = 0; i < kw.n * kw.n; i++) if (!kw.vals[i]) return [i]; return [] }
               onTapped: (c) => { if (!kw.solved) kw.sel = c }
               onWritten: (c, v) => { if (v <= kw.n) { kw.sel = c; kw.enter(v) } }
               onCleared: (c) => { kw.sel = c; kw.enter(0) } }
    Row {
        y: 1110; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
        Repeater {
            model: kw.n + 1
            Rectangle {
                width: Math.floor((842 - 8 * kw.n) / (kw.n + 1)); height: 100; radius: 14
                color: kw.sel >= 0 ? "white" : "#f2f2f2"
                border.width: 3; border.color: kw.sel >= 0 ? "black" : "#bbb"
                readonly property int digit: index + 1 <= kw.n ? index + 1 : 0
                Text {
                    anchors.centerIn: parent
                    text: parent.digit > 0 ? parent.digit : root.t("clear")
                    font.family: root.sans; font.pixelSize: root.fs(parent.digit > 0 ? 56 : 30); font.weight: Font.DemiBold
                    color: kw.sel >= 0 ? "black" : "#aaa"
                }
                MouseArea { anchors.fill: parent; onClicked: kw.enter(parent.digit) }
            }
        }
    }
    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        Btn { width: 207; label: root.t("New puzzle"); size: 24; filled: kw.solved; onClicked: kw.newPuzzle() }
        Btn { width: 207; label: kw.n + " × " + kw.n; size: 24; onClicked: kw.setSize() }
        Btn { width: 207; label: kw.showErr ? root.t("Mistakes: on") : root.t("Mistakes: off"); size: 24; onClicked: kw.showErr = !kw.showErr }
        Btn { width: 207; label: root.t("Hint"); size: 24; visible: kw.hintOn && !kw.solved; onClicked: kw.showHint() }
    }
}

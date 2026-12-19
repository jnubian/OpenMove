import QtQuick
import "HintsLogic.js" as HL
import "StarBattleLib.js" as L
Item {
    id: sw
    property int n: 8
    property var reg: []
    property var st: []              // per cell: 0 empty, 1 star, 2 cross (marked empty)
    property var res: ({})
    property string msg: ""
    property bool solved: false
    property bool showErr: true
    property real startT: 0
    property var rec: ({})
    readonly property var sizes: [8, 10]
    readonly property var tints: ["#fbe8bf", "#cfe0f7", "#d6eedc", "#f7d0d2", "#e9e1f7",
                                  "#f3f0d7", "#d2f0ef", "#f9dcc4", "#e4ecd2", "#e6e6e6"]
    readonly property int cs: Math.floor(846 / n)
    readonly property int ox: Math.floor((858 - cs * n) / 2)

    property var hintCells: []
    property var hintRefs: []
    property string hintText: ""
    property int hints: 0
    // shown via root.t(): sw.msg and hint texts from HintsLogic.js starBattle()
    // t: "Solved in %1!"  // t: "Keep going"
    // t: "This star can't be right: no board fits with it. Clear it"
    // t: "These stars can't all be right. Clear one"
    // t: "This row has only one free square left, so the star goes here"
    // t: "This column has only one free square left, so the star goes here"
    // t: "This colour has only one free square left, so the star goes here"
    // t: "Working through rows, columns and colours, this is the only square left for a star in its row"
    // t: "Working through rows, columns and colours, this is the only square left for a star in its column"
    // t: "Working through rows, columns and colours, this is the only square left for a star in its colour"
    // t: "Every board that fits the stars so far has a star here"
    // t: "Reveal: a star can go here"
    // t: "No hint: nothing is left to place"
    function clearHint() { hintCells = []; hintRefs = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        var h = HL.starBattle(sw.n, sw.reg, sw.st)
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintRefs = h.refs || []; hintText = h.text
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: sw.clearHint() }
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    onStChanged: clearHint()
    function save() { sys.writeData("starbattle", JSON.stringify(rec)) }
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function starArr() { var a = []; for (var i = 0; i < n * n; i++) a.push(st[i] === 1 ? 1 : 0); return a }
    function refresh() {
        var r = L.check(n, reg, starArr())
        res = r
        if (r.ok && !solved) finish()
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
    // true when square i borders a different region (or the board edge) in direction dr, dc
    function edge(i, dr, dc) {
        var r = Math.floor(i / n) + dr, c = i % n + dc
        if (r < 0 || c < 0 || r >= n || c >= n) return true
        return reg[r * n + c] !== reg[i]
    }
    function newPuzzle() {
        var p = L.generate(n)
        reg = p.reg; hints = 0; clearHint()
        st = L.zeros(n * n)
        solved = false
        startT = Date.now()
        refresh()
    }
    function setSize() { n = sizes[(sizes.indexOf(n) + 1) % sizes.length]; newPuzzle() }
    function tap(i) {
        if (solved) return
        var a = st.slice()
        a[i] = (a[i] + 1) % 3
        st = a
        refresh()
    }
    Component.onCompleted: {
        try { rec = JSON.parse(sys.readData("starbattle") || "{}") } catch (e) { rec = {} }
        newPuzzle()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)
    }

    AppHeader {
        id: hd; title: root.t("Star Battle")
        note: (sw.solved && sw.hints ? (sw.hints > 1 ? root.t("%1 HINTS", sw.hints) : root.t("1 HINT")) + " · " : "") + root.t("BEST %1", rec[sw.n] ? sw.secText(rec[sw.n].best) : "–")
    }
    Serif {
        id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22
        font.pixelSize: root.fs(34); color: sw.solved ? root.green : sw.hintText ? "black" : (sw.msg.indexOf("Stars placed") === 0 ? "#555" : root.accent)
        text: root.t(sw.hintText ? sw.hintText : sw.msg)
    }
    Serif {
        anchors.top: sub.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
        font.pixelSize: root.fs(26); color: "#777"
        text: root.t("One ★ per row, column and colour. Tap: star → cross → empty.")
    }
    Item {
        id: board
        x: sw.ox; y: 250; width: sw.cs * sw.n; height: sw.cs * sw.n
        Repeater {
            model: sw.n * sw.n
            Rectangle {
                readonly property int sv: sw.st[index] || 0
                readonly property bool err: sw.showErr && ((sw.res.bad && sw.res.bad[index]) || 0) === 1
                x: (index % sw.n) * sw.cs; y: Math.floor(index / sw.n) * sw.cs
                width: sw.cs; height: sw.cs
                color: sw.tints[(sw.reg[index] || 0) % sw.tints.length]
                border.width: 1; border.color: "#999"
                Text {
                    visible: parent.sv === 1
                    anchors.centerIn: parent; text: "★"
                    font.family: "Noto Sans"; font.pixelSize: Math.floor(sw.cs * 0.62)
                    color: parent.err ? root.accent : "black"
                }
                Text {
                    visible: parent.sv === 2
                    anchors.centerIn: parent; text: "×"
                    font.family: root.sans; font.pixelSize: root.fs(Math.floor(sw.cs * 0.5))
                    color: "#777"
                }
                Rectangle { visible: parent.err; anchors.fill: parent; color: "transparent"; border.width: 6; border.color: root.accent }
                // thick borders where the region changes
                Rectangle { visible: sw.edge(index, -1, 0); x: 0; y: 0; width: parent.width; height: 5; color: "black" }
                Rectangle { visible: sw.edge(index, 1, 0); x: 0; y: parent.height - 5; width: parent.width; height: 5; color: "black" }
                Rectangle { visible: sw.edge(index, 0, -1); x: 0; y: 0; width: 5; height: parent.height; color: "black" }
                Rectangle { visible: sw.edge(index, 0, 1); x: parent.width - 5; y: 0; width: 5; height: parent.height; color: "black" }
                MouseArea { anchors.fill: parent; onClicked: sw.tap(index) }
            Rectangle { visible: sw.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 8; border.color: "black" }
            }
        }
        PenCells { mode: "mark"; cellsX: sw.n; cellsY: sw.n; cellW: sw.cs; cellH: sw.cs
                   testPick: function () { return [0, 1, 2] }
                   onMarked: (c, kind) => {                // star (dot or scribble), cross = marked empty; the same mark again clears
                       if (sw.solved) return
                       var want = kind === "cross" ? 2 : 1, a = sw.st.slice(); a[c] = a[c] === want ? 0 : want; sw.st = a; sw.refresh() } }
    }
    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        Btn { width: 207; label: root.t("New puzzle"); size: 24; filled: sw.solved; onClicked: sw.newPuzzle() }
        Btn { width: 207; label: sw.n + " × " + sw.n; size: 24; onClicked: sw.setSize() }
        Btn { width: 207; label: sw.showErr ? root.t("Mistakes: on") : root.t("Mistakes: off"); size: 24; onClicked: sw.showErr = !sw.showErr }
        Btn { width: 207; label: root.t("Hint"); size: 24; visible: sw.hintOn && !sw.solved; onClicked: sw.showHint() }
    }
}

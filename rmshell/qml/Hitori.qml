import QtQuick
import "HintsLogic.js" as HL
import "HitoriLib.js" as L
Item {
    id: hw
    property int n: 5
    property var nums: []
    property var st: []              // per cell: 0 blank, 1 shaded (black), 2 circled (known white)
    property var solShade: []
    property var bad: []
    property string msg: ""
    property bool solved: false
    property bool showErr: true
    property real startT: 0
    property var rec: ({})
    readonly property var sizes: [5, 7, 9]
    readonly property int cs: Math.floor(846 / n)
    readonly property int ox: Math.floor((858 - cs * n) / 2)

    property var hintCells: []
    property var hintRefs: []
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintCells = []; hintRefs = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        var h = HL.hitori(hw.n, hw.nums, hw.st, hw.solShade)
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintRefs = h.refs || []; hintText = root.t(h.text)
        // t: "Shaded squares can't touch. Clear one of these"
        // t: "This shaded %1 has to stay white. Clear it"
        // t: "This circled %1 has to be shaded. Clear the circle"
        // t: "Three %1s in a row: the middle one stays white, so circle it"
        // t: "Three %1s in a row: shade the ends"
        // t: "Squeezed between two %1s: shading it would leave both %2s, so it stays white. Circle it"
        // t: "Two %1s sit side by side, so every other %2 in that line must be shaded"
        // t: "Next to a shaded square, so it stays white. Circle it"
        // t: "A white %1 is already in this line, so this %2 must be shaded"
        // t: "Shading this would cut the white squares in two, so it stays white. Circle it"
        // t: "Working through the numbers, this %1 must be shaded"
        // t: "Working through the numbers, this %1 stays white. Circle it"
        // t: "No sure move. Some marks may not belong: try undoing the last one"
        // t: "Reveal: shade this square"
        // t: "No hint: nothing is left to mark"
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: hw.clearHint() }
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    onStChanged: clearHint()
    function save() { sys.writeData("hitori", JSON.stringify(rec)) }
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function shadeArr() { var a = []; for (var i = 0; i < n * n; i++) a.push(st[i] === 1 ? 1 : 0); return a }
    function refresh() {
        var sh = shadeArr()
        var r = L.check(n, nums, sh)
        // a fresh puzzle repeats numbers by design: only mark a repeat once one of its cells is circled
        var b = L.zeros(n * n), i, j, t, m
        for (i = 0; i < n * n; i++) {
            if (!sh[i]) continue
            var nb = L.neighbours(n, i)
            for (j = 0; j < nb.length; j++) if (sh[nb[j]]) { b[i] = 1; b[nb[j]] = 1 }
        }
        var shown = false
        for (t = 0; t < n; t++) {
            for (var pass = 0; pass < 2; pass++) {
                var cells = []
                for (m = 0; m < n; m++) cells.push(pass ? m * n + t : t * n + m)
                for (i = 0; i < n; i++) {
                    var x = cells[i]
                    if (sh[x]) continue
                    var grp = [x], circ = st[x] === 2
                    for (j = 0; j < n; j++) {
                        var y = cells[j]
                        if (j !== i && !sh[y] && nums[y] === nums[x]) { grp.push(y); if (st[y] === 2) circ = true }
                    }
                    if (grp.length > 1 && circ) { b[x] = 1; shown = true }
                }
            }
        }
        bad = b
        if (r.ok && !solved) finish()
        var m2 = r.msg
        if (m2.indexOf("A number repeats") === 0 && !shown)
            m2 = L.connected(n, sh) ? "" : "Unshaded cells must join into one group"
        msg = solved ? "Solved in " + secText(Math.round((Date.now() - startT) / 1000)) + "!" : (m2 || "Keep going")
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
        nums = p.nums; solShade = p.shade; hints = 0; clearHint()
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
        try { rec = JSON.parse(sys.readData("hitori") || "{}") } catch (e) { rec = {} }
        newPuzzle()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)
    }

    AppHeader {
        id: hd; title: root.t("Hitori")
        note: (hw.solved && hw.hints ? (hw.hints > 1 ? root.t("%1 HINTS", hw.hints) : root.t("1 HINT")) + " · " : "") + root.t("BEST %1", rec[hw.n] ? hw.secText(rec[hw.n].best) : "–")
    }
    Serif {
        id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22
        font.pixelSize: root.fs(34); color: hw.solved ? root.green : hw.hintText ? "black" : (hw.msg === "Keep going" ? "#777" : root.accent)
        text: hw.hintText ? hw.hintText : root.t(hw.msg)
        // t: "Solved in %1!"
        // t: "Keep going"
        // t: "Shaded cells cannot touch"
        // t: "A number repeats among unshaded cells"
        // t: "Unshaded cells must join into one group"
    }
    Serif {
        id: hint; anchors.top: sub.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
        font.pixelSize: root.fs(26); color: "#777"
        text: root.t("Tap: shade → circle → blank")
    }
    Item {
        id: board
        x: hw.ox; y: 260; width: hw.cs * hw.n; height: hw.cs * hw.n
        Repeater {
            model: hw.n * hw.n
            Rectangle {
                readonly property int sv: hw.st[index] || 0
                readonly property bool err: hw.showErr && (hw.bad[index] || 0) === 1
                x: (index % hw.n) * hw.cs; y: Math.floor(index / hw.n) * hw.cs
                width: hw.cs; height: hw.cs
                color: sv === 1 ? "black" : "white"
                border.width: err ? 8 : 2
                border.color: err ? root.accent : "#333"
                Text {
                    anchors.centerIn: parent
                    text: hw.nums[index] !== undefined ? hw.nums[index] : ""
                    font.family: root.sans; font.pixelSize: root.fs(Math.floor(hw.cs * 0.46)); font.weight: Font.Bold
                    color: parent.sv === 1 ? "white" : (parent.err ? root.accent : "black")
                }
                Rectangle {
                    visible: parent.sv === 2
                    anchors.centerIn: parent
                    width: hw.cs * 0.7; height: width; radius: width / 2
                    color: "transparent"; border.width: 4; border.color: root.blue
                }
                MouseArea { anchors.fill: parent; onClicked: hw.tap(index) }
            Rectangle { visible: hw.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 8; border.color: "black" }
            Rectangle { visible: hw.hintCells.indexOf(index) >= 0 && parent.sv === 1; anchors.fill: parent; anchors.margins: 9; color: "transparent"; border.width: 4; border.color: "white" }
            }
        }
        PenCells { mode: "mark"; cellsX: hw.n; cellsY: hw.n; cellW: hw.cs; cellH: hw.cs
                   testPick: function () { return [0, 1, 2] }
                   onMarked: (c, kind) => {                // shaded cell (dot or scribble), cross = circled (known white); the same mark again clears
                       if (hw.solved) return
                       var want = kind === "cross" ? 2 : 1, a = hw.st.slice(); a[c] = a[c] === want ? 0 : want; hw.st = a; hw.refresh() } }
    }
    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        Btn { width: 207; label: root.t("New puzzle"); size: 24; filled: hw.solved; onClicked: hw.newPuzzle() }
        Btn { width: 207; label: hw.n + " × " + hw.n; size: 24; onClicked: hw.setSize() }
        Btn { width: 207; label: hw.showErr ? root.t("Mistakes: on") : root.t("Mistakes: off"); size: 24; onClicked: hw.showErr = !hw.showErr }
        Btn { width: 207; label: root.t("Hint"); size: 24; visible: hw.hintOn && !hw.solved; onClicked: hw.showHint() }
    }
}

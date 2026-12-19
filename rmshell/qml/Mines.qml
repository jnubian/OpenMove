import QtQuick
import "HintsLogic.js" as HL
Item {
    id: mn
    readonly property int cols: 9
    readonly property int rows: 12
    readonly property int count: 18
    property var mine: []
    property var open: []
    property var flag: []
    property bool flagMode: false
    property int game: 0                  // 0 fresh, 1 playing, 2 lost, 3 won
    property double started: 0
    property int secs: 0
    property var hintCells: []
    property var hintRefs: []
    property string hintText: ""
    property int hints: 0
    // hint texts from HintsLogic.js mines(), shown via root.t(mn.hintText):
    // t: "Start anywhere: the first square is always safe"
    // t: "The %1 here already has all its mines flagged, so this square is safe"
    // t: "Compare the %1 and the %2: this square can't hold a mine"
    // t: "Following the numbers around it, this square can't hold a mine"
    // t: "No hint: nothing is left to open"
    // t: "Guess: no sure move"
    // t: "Guess: no sure move. This square is about 1 in %1 to hold a mine"
    function clearHint() { hintCells = []; hintRefs = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        var h = HL.mines({ cols: mn.cols, rows: mn.rows, count: mn.count, open: mn.open, flag: mn.flag, mine: mn.mine, game: mn.game })
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintRefs = h.refs || []; hintText = h.text
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: mn.clearHint() }
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    onOpenChanged: clearHint()
    onFlagChanged: clearHint()
    function nb(i) { var r = Math.floor(i / cols), c = i % cols, out = []
        for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) { if (!dr && !dc) continue; var rr = r + dr, cc = c + dc
            if (rr >= 0 && rr < rows && cc >= 0 && cc < cols) out.push(rr * cols + cc) } return out }
    function near(i) { var n = 0, a = nb(i); for (var k = 0; k < a.length; k++) if (mine[a[k]]) n++; return n }
    function reset() { var z = []; for (var i = 0; i < rows * cols; i++) z.push(false); mine = z.slice(); open = z.slice(); flag = z.slice(); game = 0; secs = 0; hints = 0; clearHint() }
    function plant(safe) {                 // first tap is never a mine
        var m = mine.slice(), avoid = nb(safe).concat([safe]), placed = 0
        while (placed < count) { var p = Math.floor(Math.random() * rows * cols); if (!m[p] && avoid.indexOf(p) < 0) { m[p] = true; placed++ } }
        mine = m; game = 1; started = Date.now()
    }
    function tap(i) {
        if (game >= 2) return
        if (flagMode) { if (!open[i]) { var f = flag.slice(); f[i] = !f[i]; flag = f } return }
        if (flag[i] || open[i]) return
        if (game === 0) plant(i)
        if (mine[i]) { var o = open.slice(); for (var j = 0; j < o.length; j++) if (mine[j]) o[j] = true; open = o; game = 2; return }
        var op = open.slice(), stack = [i]
        while (stack.length) { var x = stack.pop(); if (op[x]) continue; op[x] = true
            if (near(x) === 0) { var a = nb(x); for (var k = 0; k < a.length; k++) if (!op[a[k]] && !mine[a[k]]) stack.push(a[k]) } }
        open = op
        var closed = 0; for (var q = 0; q < op.length; q++) if (!op[q]) closed++
        if (closed === count) { game = 3; secs = Math.floor((Date.now() - started) / 1000) }
    }
    Component.onCompleted: { reset(); if (startPage.indexOf("#hint") >= 0) { tap(Math.floor(rows / 2) * cols + Math.floor(cols / 2)); Qt.callLater(showHint) } }
    Timer { interval: 1000; repeat: true; running: mn.game === 1 && root.setting("games.liveTimer", true) !== false; onTriggered: mn.secs = Math.floor((Date.now() - mn.started) / 1000) }
    AppHeader { id: hd; title: root.t("Mines")
                note: mn.game === 2 ? root.t("BOOM") : mn.game === 3 ? root.t("CLEARED IN %1 S", mn.secs) + (mn.hints ? " · " + (mn.hints > 1 ? root.t("%1 HINTS", mn.hints) : root.t("1 HINT")) : "") : root.t("%1 LEFT", mn.count - mn.flag.filter(function(f) { return f }).length) + (root.setting("games.liveTimer", true) !== false ? " · " + root.t("%1 S", mn.secs) : "") }
    Grid {
        id: board; anchors.top: hd.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
        columns: mn.cols; spacing: 4
        Repeater {
            model: mn.rows * mn.cols
            Rectangle {
                readonly property bool isOpen: mn.open[index] === true
                readonly property int n: isOpen && !mn.mine[index] ? mn.near(index) : 0
                width: 90; height: 90; radius: 6
                color: isOpen ? (mn.mine[index] ? (mn.game === 2 ? root.accent : "black") : "white") : "#cfcfcf"
                border.color: isOpen ? "#ddd" : "#999"; border.width: 2
                Text { anchors.centerIn: parent; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(44)
                       text: parent.isOpen ? (mn.mine[index] ? "" : (parent.n || "")) : (mn.flag[index] ? "F" : "")
                       color: parent.isOpen ? (mn.mine[index] ? "white" : ["black", root.blue, root.green, root.accent, "#1a237e", "#8b1a1a", "#00838f", "black", "#777"][parent.n]) : root.accent }
                Rectangle { visible: parent.isOpen && mn.mine[index] === true; anchors.centerIn: parent; width: 40; height: 40; radius: 20; color: "white" }
                MouseArea { anchors.fill: parent; onClicked: mn.tap(index) }
                Rectangle { visible: mn.hintRefs.indexOf(index) >= 0; anchors.fill: parent; radius: 6; color: "transparent"; border.width: 5; border.color: "black" }
                Rectangle { visible: mn.hintCells.indexOf(index) >= 0; anchors.fill: parent; radius: 6; color: "transparent"; border.width: 7; border.color: root.accent }
            }
        }
    }
    Text {
        anchors.top: board.bottom; anchors.topMargin: 18; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.family: root.serif; font.pixelSize: root.fs(32); color: "black"; text: root.t(mn.hintText)
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 24
        Btn { width: 270; label: mn.flagMode ? root.t("Mode: flag") : root.t("Mode: dig"); filled: mn.flagMode; onClicked: mn.flagMode = !mn.flagMode }
        Btn { width: 270; label: root.t("New game"); onClicked: mn.reset() }
        Btn { width: 270; label: root.t("Hint"); visible: mn.hintOn && mn.game < 2; onClicked: mn.showHint() }
    }
}

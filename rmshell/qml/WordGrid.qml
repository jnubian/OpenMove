import QtQuick
import "WordHints.js" as HT
import "TypingTrainer.js" as TT
Item {
    id: wg
    // 16 letter cubes (generic distribution, Qu counts as one tile)
    readonly property var cubes: ["AAEEGN", "ABBJOO", "ACHOPS", "AFFKPS", "AOOTTW", "CIMOTU", "DEILRX", "DELRVY", "DISTTY", "EEGHNW", "EEINSU", "EHRTVW", "EIOSST", "ELRTTY", "HIMNQU", "HLNNRZ"]
    property var tiles: []
    property var path: []
    property var found: []
    property var missed: []
    property int secs: 180
    property bool running: false
    property string msg: ""
    property var dict: null
    property var wordArr: null                // dictionary words (3+ letters) as an array
    property int hints: 0                     // hints used this round
    property string hintWord: ""
    property var hintPath: []                 // tiles of the hinted word's start (first two are ringed)
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    function word() { return path.map(function(i) { return wg.tiles[i] }).join("").toLowerCase() }
    function adj(a, b) { return Math.abs(Math.floor(a / 4) - Math.floor(b / 4)) <= 1 && Math.abs(a % 4 - b % 4) <= 1 }
    function points(w) { var l = w.length; return l <= 4 ? 1 : l === 5 ? 2 : l === 6 ? 3 : l === 7 ? 5 : 11 }
    readonly property int score: found.reduce(function(a, w) { return a + wg.points(w) }, 0)
    function loadDict() { if (dict) return; var l = TT.wordLists(sys.readData("words")); dict = l.dict; wordArr = l.arr }
    function newGame() {
        loadDict(); var c = cubes.slice()
        for (var i = c.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var x = c[i]; c[i] = c[j]; c[j] = x }
        tiles = c.map(function(cube) { var f = cube[Math.floor(Math.random() * 6)]; return f === "Q" ? "QU" : f })
        path = []; found = []; missed = []; secs = 180; running = true; msg = ""; hints = 0; hintWord = ""; clearHint()
    }
    function clearHint() { hintPath = []; hintT.stop() }
    function hint() {
        if (!running) return
        var h = HT.gridWord(tiles, wordArr, found)
        if (!h) { msg = root.t("No hint: no more words on this grid"); path = []; return }
        if (hintWord !== h.word) { hintWord = h.word; hints++ }
        path = []; hintPath = h.path.slice(0, 2); hintT.restart()
        msg = root.t("%1 letters, starts at the ringed tiles", h.word.length)
    }
    Timer { id: hintT; interval: 8000; onTriggered: { wg.hintPath = []; if (wg.path.length === 0) wg.msg = "" } }
    function canMake(w) {                     // is w traceable on the grid?
        var t = tiles.map(function(x) { return x.toLowerCase() })
        function rec(pos, i, used) {
            if (pos === w.length) return true
            for (var k = 0; k < 16; k++) { if (used[k] || (i >= 0 && !wg.adj(i, k))) continue
                if (w.substr(pos, t[k].length) === t[k]) { used[k] = true; if (rec(pos + t[k].length, k, used)) return true; used[k] = false } }
            return false }
        return rec(0, -1, {})
    }
    function finish() {
        running = false; path = []; clearHint()
        var letters = {}; tiles.forEach(function(x) { x.toLowerCase().split("").forEach(function(ch) { letters[ch] = 1 }) })
        var m = []
        for (var wi = 0; wi < wordArr.length; wi++) { var w = wordArr[wi], ok = true; for (var k = 0; k < w.length; k++) if (!letters[w[k]]) { ok = false; break }
            if (ok && found.indexOf(w) < 0 && canMake(w)) m.push(w) }
        m.sort(function(a, b) { return b.length - a.length || (a < b ? -1 : 1) }); missed = m
        var best = parseInt(sys.readData("wordgrid") || "0"); if (score > best) { sys.writeData("wordgrid", String(score)); msg = root.t("New best: %1", score) } else msg = root.t("Best: %1", best)
    }
    function submit() {
        var w = word(); path = []; clearHint()
        if (w.length < 3) msg = root.t("Too short")
        else if (found.indexOf(w) >= 0) msg = root.t("Already found")
        else if (!dict[w]) msg = root.t("Not in the word list")
        else { found = [w].concat(found); msg = "+" + points(w) + "  " + w.toUpperCase() }
    }
    function tap(i) {
        if (!running) return
        clearHint()
        var at = path.indexOf(i)
        if (at >= 0) { path = path.slice(0, at); return }
        if (path.length && !adj(path[path.length - 1], i)) { path = [i]; return }
        path = path.concat([i])
    }
    Timer { interval: 1000; repeat: true; running: wg.running; onTriggered: { wg.secs--; if (wg.secs <= 0) wg.finish() } }
    Component.onCompleted: { newGame(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(hint) }
    AppHeader { id: hd; title: root.t("Word Grid"); note: wg.running ? Math.floor(wg.secs / 60) + ":" + ("0" + wg.secs % 60).slice(-2) + " · " + root.t("%1 PTS", wg.score) : root.t("TIME · %1 PTS", wg.score) + (wg.hints > 0 ? " · " + (wg.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", wg.hints)) : "") }
    Serif { id: cur; anchors.top: hd.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(wg.path.length ? 64 : 40); font.weight: Font.DemiBold; height: 80; verticalAlignment: Text.AlignVCenter
            text: wg.path.length ? wg.word().toUpperCase() : (wg.msg || root.t("Trace words through touching letters")); color: wg.path.length ? root.blue : "#777"
            font.letterSpacing: wg.path.length ? 6 : 0 }
    Grid { id: board; anchors.top: cur.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; columns: 4; spacing: 14
        Repeater { model: 16
            Rectangle { width: 190; height: 190; radius: 24
                readonly property int at: wg.path.indexOf(index)
                readonly property bool hl: wg.hintPath.indexOf(index) >= 0
                color: at >= 0 ? (at === wg.path.length - 1 ? root.blue : "#cfe0f7") : "white"; border.width: hl ? 10 : 4; border.color: hl ? root.accent : wg.running ? "black" : "#bbb"
                Text { anchors.centerIn: parent; text: wg.tiles[index] === "QU" ? "Qu" : (wg.tiles[index] || ""); font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(96)
                       color: parent.at === wg.path.length - 1 && parent.at >= 0 ? "white" : "black" }
                MouseArea { anchors.fill: parent; onClicked: wg.tap(index) } } } }
    Row { id: act; anchors.top: board.bottom; anchors.topMargin: 18; spacing: 18; visible: wg.running
        Btn { width: wg.hintsOn ? 300 : 420; label: root.t("Enter word"); filled: wg.path.length >= 3; dim: wg.path.length < 3; onClicked: wg.submit() }
        Btn { width: wg.hintsOn ? 240 : 420; label: root.t("Clear"); onClicked: { wg.path = []; wg.clearHint() } }
        Btn { width: 240; label: root.t("Hint"); visible: wg.hintsOn; onClicked: wg.hint() } }
    Caps { id: fl; anchors.top: act.bottom; anchors.topMargin: 18; text: wg.running ? root.t("FOUND %1", wg.found.length) : root.t("YOU %1 · MISSED %2", wg.found.length, wg.missed.length) + (wg.msg ? " · " + wg.msg.toUpperCase() : ""); color: "#777" }
    Flow { anchors.top: fl.bottom; anchors.topMargin: 10; anchors.bottom: btns.top; anchors.bottomMargin: 10; width: 858; spacing: 18; clip: true
        Repeater { model: wg.found; Text { text: modelData; font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; color: root.green } }
        Repeater { model: wg.running ? [] : wg.missed.slice(0, 60); Text { text: modelData; font.family: root.sans; font.pixelSize: root.fs(30); color: "#666" } } }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 420; label: root.t("End round"); dim: !wg.running; onClicked: if (wg.running) wg.finish() }
        Btn { width: 420; label: root.t("New grid"); filled: !wg.running; onClicked: wg.newGame() } }
}

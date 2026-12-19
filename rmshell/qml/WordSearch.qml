import QtQuick
Item {
    id: ws
    readonly property var themes: [
        ["Animals", ["OTTER", "BADGER", "HERON", "BEAVER", "MOOSE", "FALCON", "LIZARD", "RABBIT", "WALRUS", "PANDA", "TIGER", "ZEBRA", "CAMEL", "GECKO", "LLAMA", "RAVEN"]],
        ["Fruit", ["APPLE", "MANGO", "CHERRY", "BANANA", "PAPAYA", "LEMON", "GRAPE", "PEACH", "MELON", "GUAVA", "KIWI", "LYCHEE", "QUINCE", "APRICOT", "PLUM", "FIG"]],
        ["Space", ["PLANET", "COMET", "GALAXY", "NEBULA", "ORBIT", "ROCKET", "SATURN", "VENUS", "METEOR", "PULSAR", "QUASAR", "LUNAR", "SOLAR", "COSMOS", "MARS", "STAR"]],
        ["Kitchen", ["WHISK", "LADLE", "SPOON", "KETTLE", "OVEN", "GRATER", "SKILLET", "TOASTER", "BLENDER", "FORK", "KNIFE", "PLATE", "BOWL", "TONGS", "SIEVE", "PAN"]],
        ["Weather", ["THUNDER", "CLOUD", "STORM", "DRIZZLE", "SLEET", "BREEZE", "FROST", "HAIL", "SUNNY", "FOGGY", "MONSOON", "RAINBOW", "TORNADO", "GUST", "SNOW", "MIST"]],
        ["Music", ["PIANO", "GUITAR", "VIOLIN", "DRUMS", "FLUTE", "CELLO", "TEMPO", "CHORD", "MELODY", "RHYTHM", "OBOE", "HARP", "TUBA", "BANJO", "OPERA", "SONG"]],
        ["Sports", ["TENNIS", "SOCCER", "HOCKEY", "ROWING", "GOLF", "RUGBY", "CYCLING", "BOXING", "KARATE", "SKIING", "SAILING", "DARTS", "POLO", "JUDO", "SURFING", "CHESS"]],
        // t: "Animals"  // t: "Fruit"  // t: "Space"  // t: "Kitchen"  // t: "Weather"  // t: "Music"  // t: "Sports"  // t: "Holland"
        ["Holland", ["TULIP", "WINDMILL", "CANAL", "BICYCLE", "CHEESE", "DIKE", "POLDER", "CLOGS", "HERRING", "DUNES", "BRIDGE", "BARGE", "STROOP", "GOUDA", "DELFT", "SLUICE"]]]
    readonly property int n: 12
    property int theme: 0
    property var grid: []
    property var words: []                    // {w, cells, found}
    property int first: -1
    property var flash: []
    property int hints: 0                     // hints used in this puzzle
    property string hintWord: ""              // last hinted word (counted once)
    property int hintCell: -1                 // first letter of the hinted word while its mark shows
    property string hintText: ""
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property var dirs: [[0, 1], [1, 0], [1, 1], [-1, 1], [0, -1], [-1, 0], [-1, -1], [1, -1]]
    readonly property int found: words.filter(function(x) { return x.found }).length
    function newGame(t) {
        theme = t; var pool = themes[t][1].slice()
        for (var i = pool.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var x = pool[i]; pool[i] = pool[j]; pool[j] = x }
        var g = []; for (i = 0; i < n * n; i++) g.push("")
        var placed = []
        pool.forEach(function(w) { if (placed.length >= 12) return
            for (var tries = 0; tries < 200; tries++) {
                var d = ws.dirs[Math.floor(Math.random() * (placed.length < 6 ? 4 : 8))], r = Math.floor(Math.random() * ws.n), c = Math.floor(Math.random() * ws.n), cells = [], ok = true
                for (var k = 0; k < w.length; k++) { var rr = r + d[0] * k, cc = c + d[1] * k
                    if (rr < 0 || rr >= ws.n || cc < 0 || cc >= ws.n || (g[rr * ws.n + cc] && g[rr * ws.n + cc] !== w[k])) { ok = false; break } cells.push(rr * ws.n + cc) }
                if (!ok) continue
                cells.forEach(function(ci, k2) { g[ci] = w[k2] }); placed.push({ w: w, cells: cells, found: false }); break } })
        var abc = "AEEIOUABCDEFGHIKLMNOPRSTUVWY"
        for (i = 0; i < n * n; i++) if (!g[i]) g[i] = abc[Math.floor(Math.random() * abc.length)]
        grid = g; words = placed.sort(function(a, b) { return a.w < b.w ? -1 : 1 }); first = -1; flash = []; hints = 0; hintWord = ""; clearHint()
    }
    function lineCells(a, b) {
        var ra = Math.floor(a / n), ca = a % n, rb = Math.floor(b / n), cb = b % n, dr = Math.sign(rb - ra), dc = Math.sign(cb - ca)
        if (!(ra === rb || ca === cb || Math.abs(rb - ra) === Math.abs(cb - ca))) return null
        var out = [], len = Math.max(Math.abs(rb - ra), Math.abs(cb - ca))
        for (var k = 0; k <= len; k++) out.push((ra + dr * k) * n + ca + dc * k); return out
    }
    function clearHint() { hintCell = -1; hintText = ""; hintT.stop() }
    function hint() {
        var w = null
        for (var k = 0; k < words.length; k++) if (!words[k].found) { w = words[k]; break }
        if (!w) { hintText = root.t("No hint: every word is found"); return }
        if (hintWord !== w.w) { hintWord = w.w; hints++ }
        first = -1; hintCell = w.cells[0]; hintText = root.t("%1 (%2 letters) starts at the ringed letter", w.w, w.w.length); hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: ws.clearHint() }
    function tap(i) {
        clearHint()
        if (first < 0) { first = i; return }
        var cells = lineCells(first, i); first = -1; if (!cells) return
        var key = cells.join(), rev = cells.slice().reverse().join()
        var ws2 = words.map(function(x) { if (!x.found && (x.cells.join() === key || x.cells.join() === rev)) return { w: x.w, cells: x.cells, found: true }; return x })
        if (ws2.filter(function(x) { return x.found }).length > found) words = ws2; else { flash = cells; flashT.restart() }
    }
    Timer { id: flashT; interval: 700; onTriggered: ws.flash = [] }
    readonly property var foundCells: { var o = {}; words.forEach(function(x, k) { if (x.found) x.cells.forEach(function(c) { o[c] = k }) }); return o }
    readonly property var hues: ["#f7d0d2", "#cfe0f7", "#d6eedc", "#fbe8bf", "#e6d6f2", "#d3eeee"]
    Component.onCompleted: { newGame(Math.floor(Math.random() * themes.length)); if (startPage.indexOf("#hint") >= 0) Qt.callLater(hint) }
    AppHeader { id: hd; title: root.t("Word Search"); note: ws.found === ws.words.length && ws.hints > 0 ? ws.found + "/" + ws.words.length + " · " + (ws.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", ws.hints))
                                                                                          : root.t(ws.themes[ws.theme][0]).toUpperCase() + " · " + ws.found + "/" + ws.words.length }
    Grid { id: board; anchors.top: hd.bottom; anchors.topMargin: 10; columns: ws.n
        Repeater { model: ws.n * ws.n
            Rectangle { width: 71.5; height: 71.5; radius: 10
                readonly property var fk: ws.foundCells[index]
                border.width: ws.hintCell === index ? 7 : 0; border.color: root.accent
                color: ws.first === index ? root.amber : ws.flash.indexOf(index) >= 0 ? "#ddd" : fk !== undefined ? ws.hues[fk % ws.hues.length] : "white"
                Text { anchors.centerIn: parent; text: ws.grid[index] || ""; font.family: root.sans; font.weight: Font.DemiBold; font.pixelSize: root.fs(40)
                       color: parent.fk !== undefined ? "black" : "#333" }
                MouseArea { anchors.fill: parent; onClicked: ws.tap(index) } } } }
    Caps { id: tip; anchors.top: board.bottom; anchors.topMargin: 12; text: ws.hintText !== "" ? ws.hintText.toUpperCase() : ws.first >= 0 ? root.t("NOW TAP THE LAST LETTER") : root.t("TAP THE FIRST LETTER, THEN THE LAST"); color: ws.hintText !== "" ? root.accent : ws.first >= 0 ? root.amber : "#777"; width: 858; wrapMode: Text.WordWrap }
    Flow { anchors.top: tip.bottom; anchors.topMargin: 16; width: 858; spacing: 14
        Repeater { model: ws.words
            Text { width: 270; text: modelData.w; font.family: root.sans; font.pixelSize: root.fs(34); font.weight: modelData.found ? Font.Normal : Font.DemiBold
                   font.strikeout: modelData.found; color: modelData.found ? "#aaa" : "black" } } }
    Row { anchors.bottom: parent.bottom; spacing: ws.hintsOn ? 14 : 18
        Btn { width: ws.hintsOn ? 330 : 420; size: 28; label: root.t("Theme: %1 ›", root.t(ws.themes[(ws.theme + 1) % ws.themes.length][0])); onClicked: ws.newGame((ws.theme + 1) % ws.themes.length) }
        Btn { width: 170; label: root.t("Hint"); size: 28; visible: ws.hintsOn; dim: ws.found === ws.words.length; onClicked: ws.hint() }
        Btn { width: ws.hintsOn ? 330 : 420; label: root.t("New puzzle"); filled: ws.found === ws.words.length; onClicked: ws.newGame(ws.theme) } }
}

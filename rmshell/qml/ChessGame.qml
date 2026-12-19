import QtQuick
import "Chess.js" as Ch
Item {
    id: cg
    property var st: Ch.start()
    property var history: []
    property int sel: -1
    property var targets: []
    property var last: null
    property int level: 1
    property bool thinking: false
    property string status: ""
    // [name, depth, ms] for the built-in engine; [name, elo, ms, "sf"] for Stockfish (elo 0 = full strength)
    // t: "Easy"
    // t: "Medium"
    // t: "Hard"
    // t: "Club 1400"
    // t: "Strong 1900"
    // t: "Master 2400"
    // t: "Stockfish"
    readonly property var levels: engine.available
        ? [["Easy", 1, 400], ["Medium", 3, 2500], ["Hard", 5, 6000], ["Club 1400", 1400, 800, "sf"], ["Strong 1900", 1900, 1200, "sf"],
           ["Master 2400", 2400, 2000, "sf"], ["Stockfish", 0, 4000, "sf"]]
        : [["Easy", 1, 400], ["Medium", 3, 2500], ["Hard", 5, 6000]]
    readonly property bool sfLevel: levels[level].length > 3
    property bool meWhite: true         // which side the human plays (saved with the game)
    // Face to face: two people at one tablet, white at the bottom and black at the top. Both sides are played
    // by people, so there is no engine and no flipping; the top band (messages and captured pieces) is turned
    // 180 degrees for the player at the top.
    property bool ftf: false
    readonly property bool flip: !meWhite && !ftf
    readonly property string sideSet: root.setting("games.chess.side", "white")   // white | black | random, used for the next new game
    property string asked: ""          // FEN we asked Stockfish about (ignore stale answers)
    function sq(i) { return "abcdefgh"[i % 8] + (8 - Math.floor(i / 8)) }
    function fen(s0) {
        var rows = []
        for (var r = 0; r < 8; r++) {
            var row = "", e = 0
            for (var f = 0; f < 8; f++) { var p = s0.b[r * 8 + f]; if (p === "") e++; else { if (e) row += e; e = 0; row += p } }
            rows.push(row + (e ? e : ""))
        }
        return rows.join("/") + (s0.w ? " w " : " b ") + (s0.c || "-") + " " + (s0.ep >= 0 ? sq(s0.ep) : "-") + " 0 " + (Math.floor(history.length / 2) + 1)
    }
    // Settings › Apps & games: games.chess.theme (green|brown|grey), .hints (legal-move dots), .thinkTime (0.5|1|2)
    readonly property string theme: root.setting("games.chess.theme", "green")
    readonly property bool legalDots: root.setting("games.chess.hints", true) !== false
    // Hint button: one good move for the human, from Stockfish (a short full-strength search of the current position,
    // asked while the engine is idle on the human's turn) or the built-in engine when Stockfish is not installed.
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property var hintMv: null
    property string hintText: ""
    property string hintAsked: ""      // FEN of an outstanding hint request; moves and new games wait for the answer
    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    // Ch.whyMove (Chess.js) reasons:
    // t: "Checkmate"
    // t: "Promotes the pawn"
    // t: "Castles to protect your king"
    // t: "Takes the %1"
    // t: "Takes the %1 and gives check"
    // t: "Takes the pawn en passant"
    // t: "Gives check"
    // t: "The engine's best move"
    function setHint(m) { if (!hintMv) hints++; hintMv = m; hintText = root.t("Hint: %1", root.t(Ch.whyMove(st, m))); hintT.restart() }
    function fallbackHint() { var m = Ch.bestMove(st, 3, 300); if (m) setHint(m); else hintText = "" }
    function showHint() {
        if (thinking || hintAsked !== "" || st.w !== meWhite || status === "mate" || status === "stalemate") return
        if (hintMv) { hintT.restart(); return }
        if (engine.available) { hintAsked = fen(st); hintText = root.t("Hint: asking Stockfish…"); hintGuard.restart(); engine.go(hintAsked, 300, 0) }
        else fallbackHint()
    }
    function finishHint(uci) {
        var f = -1, t = -1
        if (uci && uci.length >= 4) { f = "abcdefgh".indexOf(uci[0]) + (8 - Number(uci[1])) * 8; t = "abcdefgh".indexOf(uci[2]) + (8 - Number(uci[3])) * 8 }
        var m = Ch.legal(st, false).filter(function(x) { return x.f === f && x.t === t })
        if (m.length) setHint(m[0]); else fallbackHint()
    }
    Timer { id: hintT; interval: 8000; onTriggered: cg.clearHint() }
    Timer { id: hintGuard; interval: 2500; onTriggered: if (cg.hintAsked !== "") { cg.hintAsked = ""; cg.fallbackHint() } }
    readonly property real tscale: Number(root.setting("games.chess.thinkTime", 1)) || 1
    readonly property var themes: ({ green: ["#eef2e6", "#6f9a63"], brown: ["#f0d9b5", "#b58863"], grey: ["#ffffff", "#9a9a9a"] })
    function think_ms(i) { return Math.round(levels[i][2] * tscale) }
    function askEngine() {
        asked = fen(st)
        engine.go(asked, think_ms(level), levels[level][1])
    }
    Connections {
        target: engine
        function onBestMove(uci, cp, mate) {
            if (cg.hintAsked !== "") {
                var ok = cg.hintAsked === cg.fen(cg.st) && !cg.thinking
                cg.hintAsked = ""; hintGuard.stop()
                if (ok) cg.finishHint(uci); else cg.hintText = ""
                return
            }
            if (!cg.thinking || cg.asked !== cg.fen(cg.st)) return
            cg.thinking = false
            var f = -1, t = -1
            if (uci && uci.length >= 4) { f = "abcdefgh".indexOf(uci[0]) + (8 - Number(uci[1])) * 8; t = "abcdefgh".indexOf(uci[2]) + (8 - Number(uci[3])) * 8 }
            var m = Ch.legal(cg.st, false).filter(function(x) { return x.f === f && x.t === t })
            if (m.length) cg.play(m[0])
            else { var b = Ch.bestMove(cg.st, 3, 2500); if (b) cg.play(b) }
        }
        function onFailed(why) {
            if (cg.hintAsked !== "") { cg.hintAsked = ""; hintGuard.stop(); cg.fallbackHint(); return }
            if (!cg.thinking) return
            var b = Ch.bestMove(cg.st, 3, 2500); cg.thinking = false; if (b) cg.play(b)
        }
    }
    readonly property var glyph: ({ K: "♔", Q: "♕", R: "♖", B: "♗", N: "♘", P: "♙", k: "♚", q: "♛", r: "♜", b: "♝", n: "♞", p: "♟" })
    function save() { sys.writeData("chess", JSON.stringify({ st: st, history: history, level: level, white: meWhite })) }
    function play(m) {
        clearHint()
        history = history.concat([st]); st = Ch.make(st, m); last = m; sel = -1; targets = []
        status = Ch.status(st); save()
        if (!ftf && st.w !== meWhite && status !== "mate" && status !== "stalemate") { thinking = true; think.start() }
    }
    function tap(i) {
        if (thinking || hintAsked !== "" || (!ftf && st.w !== meWhite) || status === "mate" || status === "stalemate") return
        clearHint()
        var t = targets.filter(function(m) { return m.t === i })
        if (sel >= 0 && t.length) { play(t[0]); return }
        var mine = ftf ? st.w : meWhite                    // the side whose pieces may be picked up
        if (st.b[i] !== "" && (st.b[i] === st.b[i].toUpperCase()) === mine) { sel = i; targets = Ch.legal(st, false).filter(function(m) { return m.f === i }) }
        else { sel = -1; targets = [] }
    }
    Timer { id: think; interval: 60; onTriggered: { if (cg.sfLevel) { cg.askEngine(); return } var m = Ch.bestMove(cg.st, cg.levels[cg.level][1], cg.think_ms(cg.level)); cg.thinking = false; if (m) cg.play(m) } }
    Component.onCompleted: { if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try { var o = JSON.parse(sys.readData("chess") || "null"); if (o && o.st) { st = o.st; history = o.history || []; level = Math.min(o.level || 1, levels.length - 1); meWhite = o.white !== false; status = Ch.status(st) } } catch (e) {}
        if (!ftf && st.w !== meWhite && status !== "mate" && status !== "stalemate") { thinking = true; think.start() } }
    function newGame() {
        if (hintAsked !== "") return
        clearHint(); hints = 0
        if (thinking) { engine.stop(); thinking = false }
        think.stop()
        var s0 = sideSet
        meWhite = s0 === "black" ? false : s0 === "random" ? Math.random() < 0.5 : true
        st = Ch.start(); history = []; last = null; sel = -1; targets = []; status = ""; save()
        if (!ftf && !meWhite) { thinking = true; think.start() }
    }
    function undoSteps() { return ftf ? 1 : st.w === meWhite ? 2 : 1 }   // back to the human's turn, before their last move
    function canUndo() { return !thinking && hintAsked === "" && history.length - undoSteps() >= (ftf || meWhite ? 0 : 1) }
    function toggleFtf() {
        ftf = !ftf; clearHint(); sel = -1; targets = []
        if (thinking) { engine.stop(); thinking = false }
        think.stop()
        if (!ftf && st.w !== meWhite && status !== "mate" && status !== "stalemate") { thinking = true; think.start() }
    }
    function undo() {
        var n = undoSteps()
        if (!canUndo()) return
        clearHint()
        st = history[history.length - n]; history = history.slice(0, history.length - n)
        last = null; sel = -1; targets = []; status = Ch.status(st); save()
    }
    function nextSide() { var o = ["white", "black", "random"]; root.setSetting("games.chess.side", o[(o.indexOf(sideSet) + 1) % 3]) }
    // Captured pieces: the top row shows what the player at the top took, the bottom row what the bottom player took.
    readonly property var capTopList: ftf ? captured.filter(function(p) { return p === p.toUpperCase() })
                                          : captured.filter(function(p) { return (p === p.toLowerCase()) === meWhite })
    readonly property var capBotList: ftf ? captured.filter(function(p) { return p === p.toLowerCase() })
                                          : captured.filter(function(p) { return (p === p.toUpperCase()) === meWhite })
    readonly property var captured: {
        var full = "rnbqkbnrppppppppPPPPPPPPRNBQKBNR".split(""), b = st.b.slice()
        for (var i = 0; i < 64; i++) { var k = full.indexOf(b[i]); if (b[i] !== "" && k >= 0) full.splice(k, 1) }
        return full
    }
    function material(w) { var v = { p: 1, n: 3, b: 3, r: 5, q: 9, k: 0 }, s = 0; captured.forEach(function(p) { if ((p === p.toUpperCase()) !== w) s += v[p.toLowerCase()] }); return s }
    AppHeader { id: hd; title: root.t("Chess"); note: cg.ftf ? root.t("FACE TO FACE") : cg.hints > 0 && cg.status === "mate" && cg.st.w !== cg.meWhite ? (cg.hints === 1 ? root.t("%1 · 1 HINT", root.t(cg.levels[cg.level][0]).toUpperCase()) : root.t("%1 · %2 HINTS", root.t(cg.levels[cg.level][0]).toUpperCase(), cg.hints)) : root.t(cg.levels[cg.level][0]).toUpperCase() }
    // Face to face: the message for the player at the top, turned round so they can read it.
    Text { id: topMsg; visible: cg.ftf; anchors.top: hd.bottom; anchors.topMargin: 8; width: 858; height: cg.ftf ? 50 : 0; rotation: 180
           horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; color: root.accent
           text: cg.status === "mate" ? (cg.st.w ? root.t("Checkmate · black wins!") : root.t("Checkmate · white wins!")) : cg.status === "stalemate" ? root.t("Stalemate")
                 : !cg.st.w ? (cg.status === "check" ? root.t("Check! Black, your move") : root.t("Black, your move")) : "" }
    Row { id: capTop; anchors.top: cg.ftf ? topMsg.bottom : hd.bottom; anchors.topMargin: 4; height: 54; spacing: 0; rotation: cg.ftf ? 180 : 0
        Repeater { model: cg.capTopList
            Text { text: cg.glyph[modelData]; font.family: "Noto Sans"; font.pixelSize: 42 } }
        Caps { anchors.verticalCenter: parent.verticalCenter; visible: !cg.ftf; text: cg.material(cg.meWhite) > cg.material(!cg.meWhite) ? "  +" + (cg.material(cg.meWhite) - cg.material(!cg.meWhite)) : ""; color: "#178a3c" } }
    Grid {
        id: board; anchors.top: capTop.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; columns: 8
        Repeater {
            model: 64
            Rectangle {
                readonly property int bi: Ch.viewIndex(index, cg.flip)     // board square shown in this cell
                readonly property int r: Math.floor(bi / 8)
                readonly property int f: bi % 8
                readonly property bool dark: (r + f) % 2 === 1
                readonly property bool isTarget: cg.legalDots && cg.targets.some(function(m) { return m.t === bi })
                readonly property bool lastMv: cg.last !== null && (cg.last.f === bi || cg.last.t === bi)
                readonly property string p: cg.st.b[bi]
                width: 106; height: 106
                color: lastMv ? (dark ? "#c9a640" : "#f0dc8a") : dark ? cg.themes[cg.theme][1] : cg.themes[cg.theme][0]
                border.width: cg.sel === bi ? 6 : 0; border.color: root.accent
                Text { anchors.centerIn: parent; anchors.verticalCenterOffset: 3; text: p ? cg.glyph[p] : ""; font.family: "Noto Sans"; font.pixelSize: 84
                       color: (p === "K" || p === "k") && cg.status !== "" && cg.status !== "stalemate" && ((p === "K") === cg.st.w) ? root.accent : "black" }
                Rectangle { visible: cg.hintMv !== null && (cg.hintMv.f === bi || cg.hintMv.t === bi); anchors.fill: parent; anchors.margins: 4; color: "transparent"; border.width: 8
                            border.color: cg.hintMv !== null && cg.hintMv.f === bi ? "black" : root.accent }
                Rectangle { visible: parent.isTarget; anchors.centerIn: parent; width: parent.p ? 96 : 30; height: width; radius: width / 2
                            color: parent.p ? "transparent" : root.accent; border.width: parent.p ? 6 : 0; border.color: root.accent }
                Text { visible: index % 8 === 0; x: 4; y: 2; text: 8 - r; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; color: dark ? "white" : "#666" }
                Text { visible: index >= 56; anchors.right: parent.right; anchors.rightMargin: 5; anchors.bottom: parent.bottom; text: "abcdefgh"[f]
                       font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; color: dark ? "white" : "#666" }
                MouseArea { anchors.fill: parent; onClicked: cg.tap(bi) }
            }
        }
    }
    Row { id: capBot; anchors.top: board.bottom; anchors.topMargin: 6; height: 54
        Repeater { model: cg.capBotList
            Text { text: cg.glyph[modelData]; font.family: "Noto Sans"; font.pixelSize: 42 } } }
    Serif { id: stat; anchors.top: capBot.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(cg.ftf ? 46 : cg.hintText && !cg.thinking && cg.status !== "mate" && cg.status !== "stalemate" ? 36 : 54); font.weight: Font.DemiBold
            color: cg.status === "mate" ? root.accent : "black"
            text: cg.ftf ? (cg.status === "mate" ? (cg.st.w ? root.t("Checkmate · white wins!") : root.t("Checkmate · black wins!")) : cg.status === "stalemate" ? root.t("Stalemate")
                             : cg.st.w ? (cg.status === "check" ? root.t("Check! White, your move") : root.t("White, your move")) : "")
            : cg.status === "mate" ? (cg.st.w === cg.meWhite ? root.t("Checkmate · computer wins") : root.t("Checkmate · you win!")) : cg.status === "stalemate" ? root.t("Stalemate")
                  : cg.hintText && !cg.thinking ? (cg.hintMv ? root.t("%1 (dark ring: from, red ring: to)", cg.hintText) : cg.hintText)
                  : cg.thinking ? (cg.sfLevel ? root.t("Stockfish is thinking…") : root.t("Thinking…")) : cg.status === "check" ? root.t("Check!") : cg.st.w === cg.meWhite ? root.t("Your move") : "" }
    Row {
        anchors.bottom: parent.bottom; spacing: 12
        NewBtn { width: cg.ftf ? 200 : cg.hintOn ? 170 : 210; size: cg.hintOn || cg.ftf ? 26 : 32; caption: root.t("New game"); busy: cg.history.length > (cg.meWhite ? 0 : 1) && cg.status !== "mate" && cg.status !== "stalemate"; onConfirmed: cg.newGame() }
        Btn { width: cg.ftf ? 160 : cg.hintOn ? 120 : 150; size: cg.hintOn || cg.ftf ? 28 : 32; label: root.t("Undo"); dim: !cg.canUndo(); onClicked: cg.undo() }
        Btn { width: 120; visible: cg.hintOn && !cg.ftf; label: root.t("Hint"); dim: cg.thinking || cg.st.w !== cg.meWhite || cg.status === "mate" || cg.status === "stalemate"; onClicked: cg.showHint() }
        Btn { width: cg.hintOn ? 170 : 190; visible: !cg.ftf; size: cg.hintOn ? 22 : 26; label: cg.sideSet === "white" ? root.t("As White") : cg.sideSet === "black" ? root.t("As Black") : root.t("Random side"); onClicked: cg.nextSide() }
        Btn { width: cg.hintOn ? 200 : 254; visible: !cg.ftf; label: root.t(cg.levels[cg.level][0]); size: 26; onClicked: { cg.level = (cg.level + 1) % cg.levels.length; cg.save() } }
    }
    Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 110; anchors.horizontalCenter: parent.horizontalCenter; width: 420; height: 84; size: 28
          label: cg.ftf ? root.t("‹ Play the computer") : root.t("Face to face"); onClicked: cg.toggleFtf() }
}

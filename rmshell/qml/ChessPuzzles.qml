import QtQuick
import "Chess.js" as Ch
import "ChessPuzzleData.js" as Data
import "ChessPuzzleLib.js" as PL
// Chess puzzles from the Lichess puzzle database (CC0). Three modes: the daily puzzle, rated puzzles
// (your puzzle rating goes up and down) and puzzles by theme. Board drawing follows ChessGame.qml.
Item {
    id: app
    property string screen: "menu"          // menu | themes | play
    property string mode: "rated"           // daily | rated | theme
    property string themeKey: ""
    property string themeName: ""
    property int themePage: 0
    property string notice: ""              // no-puzzles note for the menu and theme screens
    property var pz: null                   // the puzzle being solved (PL.unpack)
    property var board: null                // position on the board
    property bool meWhite: true             // the side the player is solving for
    property int step: 1                    // index in pz.moves of the next move
    property int sel: -1
    property var targets: []
    property var lastMv: null               // { f, t } of the last move, for the highlight
    property var promo: null                // { f, t } while the player picks the promotion piece
    property bool mistake: false            // a wrong move was played on this puzzle
    property bool scored: false             // this puzzle has already changed the stats
    property bool finished: false           // solved, or the solution was shown
    property int tone: 0                    // message colour: 0 plain, 1 good, 2 wrong
    property string msg: ""
    property string ratingNote: ""
    property var stats: ({ solved: 0, tried: 0, streak: 0, best: 0, rating: PL.START_RATING, seen: [], daily: "", dailyWin: false })
    readonly property var themes: PL.themeList(Data.PUZZLES, 20)
    readonly property int themePages: Math.max(1, Math.ceil(themes.length / 8))
    readonly property string today: root.fmtDate(new Date(), "yyyy-MM-dd")
    readonly property bool dailyDone: stats.daily === today
    readonly property bool flip: !meWhite
    readonly property bool inCheck: board !== null && !finished && Ch.status(board) === "check"
    readonly property string theme: root.setting("games.chess.theme", "green")
    readonly property var themeColours: ({ green: ["#eef2e6", "#6f9a63"], brown: ["#f0d9b5", "#b58863"], grey: ["#ffffff", "#9a9a9a"] })
    readonly property var glyph: ({ K: "♔", Q: "♕", R: "♖", B: "♗", N: "♘", P: "♙", k: "♚", q: "♛", r: "♜", b: "♝", n: "♞", p: "♟" })

    function save() { sys.writeData("chesspuzzles", JSON.stringify(stats)) }
    function patch(p) {
        var s = {}
        for (var k in stats) s[k] = stats[k]
        for (var j in p) s[j] = p[j]
        stats = s
        save()
    }
    function load() {
        try {
            var o = JSON.parse(sys.readData("chesspuzzles") || "null")
            if (o) stats = { solved: o.solved || 0, tried: o.tried || 0, streak: o.streak || 0, best: o.best || 0,
                             rating: o.rating || PL.START_RATING, seen: o.seen || [], daily: o.daily || "", dailyWin: !!o.dailyWin }
        } catch (e) {}
    }
    Component.onCompleted: {
        load()
        // screenshot hooks: "#themes", "#daily", "#rated"
        if (startPage.indexOf("#themes") >= 0) screen = "themes"
        else if (startPage.indexOf("#daily") >= 0) startDaily()
        else if (startPage.indexOf("#rated") >= 0) startRated()
    }

    // ---- starting puzzles ----
    function begin(m, i, alreadyScored) {
        mode = m; notice = ""
        pz = PL.unpack(Data.PUZZLES[i])
        scored = alreadyScored
        patch({ seen: PL.remember(stats.seen, i) })
        screen = "play"
        restart()
    }
    function restart() {
        var st = PL.startState(Ch, pz)
        promo = null; sel = -1; targets = []; finished = false; tone = 0; ratingNote = ""; mistake = false
        if (!st) { board = null; finished = true; msg = root.t("This puzzle could not be loaded. Tap Next."); return }
        board = st
        meWhite = st.w
        step = 1
        var o = PL.parseUci(pz.moves[0])
        lastMv = { f: o.f, t: o.t }
        msg = meWhite ? root.t("Find the best move for White.") : root.t("Find the best move for Black.")
    }
    function startDaily() { begin("daily", PL.dailyIndex(Data.PUZZLES, today), dailyDone) }
    function startRated() {
        var i = PL.pickRated(Data.PUZZLES, stats.rating, stats.seen, Math.random)
        if (i < 0) { msg = notice = root.t("No puzzles left. Try a theme."); return }
        begin("rated", i, false)
    }
    function startTheme(key, label) { themeKey = key; themeName = label; nextTheme() }
    function nextTheme() {
        var i = PL.pickTheme(Data.PUZZLES, themeKey, stats.rating, stats.seen, Math.random)
        if (i < 0) { msg = notice = root.t("No puzzles for this theme."); screen = "themes"; return }
        begin("theme", i, false)
    }
    function next() {
        if (mode === "rated") startRated()
        else if (mode === "theme") nextTheme()
        else screen = "menu"
    }

    // ---- stats ----
    function record(win) {
        scored = true
        var p = { tried: stats.tried + 1, solved: stats.solved + (win ? 1 : 0), streak: win ? stats.streak + 1 : 0 }
        p.best = Math.max(stats.best, p.streak)
        ratingNote = ""
        if (mode === "rated") {
            p.rating = PL.newRating(stats.rating, pz.rating, win)
            var d = p.rating - stats.rating
            ratingNote = root.t("Puzzle rating %1 → %2 (%3)", stats.rating, p.rating, (d >= 0 ? "+" : "") + d)
        }
        if (mode === "daily") { p.daily = today; p.dailyWin = win }
        patch(p)
    }

    // ---- moves ----
    function tryMove(f, t, letter) {
        var u = PL.uciOf(f, t, letter)
        var after = PL.applyUci(Ch, board, u)
        sel = -1; targets = []
        if (!after) return
        if (!PL.isExpected(Ch, pz, step, u, after)) {
            mistake = true
            if (!scored) record(false)
            tone = 2
            msg = root.t("Not quite. Try again, or tap Solution to see the answer.")
            return
        }
        board = after
        lastMv = { f: f, t: t }
        step++
        if (step < pz.moves.length) {                     // the opponent answers
            var r = PL.applyUci(Ch, board, pz.moves[step])
            if (r) { board = r; var o = PL.parseUci(pz.moves[step]); lastMv = { f: o.f, t: o.t }; step++ }
        }
        if (step >= pz.moves.length) {
            finished = true
            if (!scored) record(true)
            tone = mistake ? 0 : 1
            msg = mistake ? root.t("Solved, but the first try was wrong.") : root.t("Correct!")
            return
        }
        tone = 0
        msg = root.t("Good. Find the next move.")
    }
    function showSolution() {
        if (finished || !board) return
        var r = PL.playRest(Ch, pz, step, board)
        board = r.st
        if (r.last) lastMv = { f: r.last.f, t: r.last.t }
        step = pz.moves.length
        sel = -1; targets = []; promo = null
        finished = true
        if (!scored) record(false)
        tone = 0
        msg = root.t("Here is the solution. Tap Next for another puzzle.")
    }
    function tap(i) {
        if (finished || promo !== null || board === null) return
        if (sel >= 0) {
            var hit = targets.filter(function (m) { return m.t === i })
            if (hit.length) {
                if (hit[0].promo) { promo = { f: sel, t: i }; sel = -1; targets = []; return }
                tryMove(sel, i, "")
                return
            }
        }
        var p = board.b[i]
        if (p !== "" && Ch.white(p) === meWhite) {
            sel = i
            targets = Ch.legal(board, false).filter(function (m) { return m.f === i })
        } else { sel = -1; targets = [] }
    }
    function choosePromo(letter) {
        var p = promo
        promo = null
        tryMove(p.f, p.t, letter)
    }

    // ---- menu ----
    Item {
        id: menuGroup
        anchors.fill: parent
        visible: app.screen === "menu"
        Caps { anchors.bottom: bDaily.top; anchors.bottomMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; color: "#a00"; text: app.notice }
        Caps { id: statLine; y: hd.y + hd.height + 24; anchors.horizontalCenter: parent.horizontalCenter; color: "#555"
               text: root.t("Solved %1 of %2", app.stats.solved, app.stats.tried) + "   ·   " + root.t("Streak %1", app.stats.streak) + "   ·   " + root.t("Best %1", app.stats.best) }
        Text { id: ratingBig; anchors.top: statLine.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter
               text: app.stats.rating; font.family: root.serif; font.pixelSize: root.fs(110); font.weight: Font.DemiBold }
        Caps { anchors.top: ratingBig.bottom; anchors.horizontalCenter: parent.horizontalCenter; text: root.t("Your puzzle rating"); color: "#555" }
        Btn { id: bDaily; anchors.top: parent.top; anchors.topMargin: 480; anchors.horizontalCenter: parent.horizontalCenter; width: 780; height: 110
              filled: true; label: root.t("Daily puzzle"); size: 40; onClicked: app.startDaily() }
        Serif { anchors.top: bDaily.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; width: 780; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                font.pixelSize: root.fs(30); color: "#444"
                text: app.dailyDone ? (app.stats.dailyWin ? root.t("Solved today. You can try it again for practice.") : root.t("Missed today. You can still try it.")) : root.t("One new puzzle every day.") }
        Btn { id: bRated; anchors.top: bDaily.bottom; anchors.topMargin: 110; anchors.horizontalCenter: parent.horizontalCenter; width: 780; height: 110
              label: root.t("Rated puzzles"); size: 40; onClicked: app.startRated() }
        Serif { anchors.top: bRated.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; width: 780; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                font.pixelSize: root.fs(30); color: "#444"; text: root.t("Your rating goes up when you solve a puzzle and down when you miss one.") }
        Btn { id: bTheme; anchors.top: bRated.bottom; anchors.topMargin: 110; anchors.horizontalCenter: parent.horizontalCenter; width: 780; height: 110
              label: root.t("By theme"); size: 40; onClicked: { app.themePage = 0; app.screen = "themes" } }
        Serif { anchors.top: bTheme.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; width: 780; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                font.pixelSize: root.fs(30); color: "#444"; text: root.t("Practise forks, pins, mates and more.") }
        Serif { anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 780; horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#666"
                text: root.t("Puzzles from the Lichess puzzle database (lichess.org), CC0 licence. Each puzzle starts after the opponent's first move.") }
    }

    // ---- theme picker ----
    Item {
        id: themeGroup
        anchors.fill: parent
        visible: app.screen === "themes"
        Caps { anchors.top: themeHead.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; color: "#a00"; text: app.notice }
        Caps { id: themeHead; y: hd.y + hd.height + 24; anchors.horizontalCenter: parent.horizontalCenter; color: "#555"
               text: root.t("Pick a theme (page %1 of %2)", app.themePage + 1, app.themePages) }
        Repeater {
            model: app.themes.slice(app.themePage * 8, app.themePage * 8 + 8)
            Btn {
                readonly property var entry: modelData
                x: (858 - width) / 2; y: themeHead.y + 60 + index * 112
                width: 780; height: 96; size: 36
                label: root.t(entry.label) + "  (" + entry.count + ")"
                onClicked: app.startTheme(entry.key, entry.label)
            }
        }
        Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 220; anchors.left: parent.left; anchors.leftMargin: 29; width: 300
              label: root.t("‹ Prev"); dim: app.themePage === 0; onClicked: if (app.themePage > 0) app.themePage-- }
        Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 220; anchors.right: parent.right; anchors.rightMargin: 29; width: 300
              label: root.t("Next ›"); dim: app.themePage >= app.themePages - 1; onClicked: if (app.themePage < app.themePages - 1) app.themePage++ }
        Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 60; anchors.horizontalCenter: parent.horizontalCenter; width: 300
              label: root.t("‹ Menu"); onClicked: app.screen = "menu" }
    }

    // ---- playing ----
    AppHeader { id: hd; title: root.t("Chess Puzzles")
                note: app.screen === "play" ? (app.mode === "daily" ? root.t("DAILY") : app.mode === "theme" ? root.t(app.themeName).toUpperCase() : root.t("RATED"))
                                             : root.t("RATING %1", app.stats.rating) }
    Item {
        id: playGroup
        anchors.fill: parent
        visible: app.screen === "play"
        Caps { id: info; y: hd.y + hd.height + 8; anchors.horizontalCenter: parent.horizontalCenter; color: "#555"
               text: app.pz ? (app.meWhite ? root.t("You play White") : root.t("You play Black")) + "   ·   " + root.t("Puzzle rating %1", app.pz.rating) : "" }
        Grid {
            id: boardGrid; anchors.top: info.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; columns: 8
            Repeater {
                model: 64
                Rectangle {
                    readonly property int bi: Ch.viewIndex(index, app.flip)     // board square shown in this cell
                    readonly property int r: Math.floor(bi / 8)
                    readonly property int f: bi % 8
                    readonly property bool dark: (r + f) % 2 === 1
                    readonly property bool isTarget: app.targets.some(function (m) { return m.t === bi })
                    readonly property bool lastHere: app.lastMv !== null && (app.lastMv.f === bi || app.lastMv.t === bi)
                    readonly property string p: app.board ? app.board.b[bi] : ""
                    width: 106; height: 106
                    color: lastHere ? (dark ? "#c9a640" : "#f0dc8a") : dark ? app.themeColours[app.theme][1] : app.themeColours[app.theme][0]
                    border.width: app.sel === bi ? 6 : 0; border.color: root.accent
                    Text { anchors.centerIn: parent; anchors.verticalCenterOffset: 3; text: p ? app.glyph[p] : ""; font.family: "DejaVu Sans"; font.pixelSize: 84
                           color: (p === "K" || p === "k") && app.inCheck && (Ch.white(p) === app.board.w) ? root.accent : "black" }
                    Rectangle { visible: parent.isTarget; anchors.centerIn: parent; width: parent.p ? 96 : 30; height: width; radius: width / 2
                                color: parent.p ? "transparent" : root.accent; border.width: parent.p ? 6 : 0; border.color: root.accent }
                    Text { visible: index % 8 === 0; x: 4; y: 2; text: 8 - r; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold
                           color: dark ? "white" : "#888" }
                    Text { visible: index >= 56; anchors.right: parent.right; anchors.rightMargin: 5; anchors.bottom: parent.bottom; text: "abcdefgh"[f]
                           font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; color: dark ? "white" : "#888" }
                    MouseArea { anchors.fill: parent; onClicked: app.tap(bi) }
                }
            }
        }
        Serif { id: message; anchors.top: boardGrid.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; width: 858
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(44); font.weight: Font.DemiBold
                color: app.tone === 1 ? "#178a3c" : app.tone === 2 ? root.accent : "black"
                text: app.msg }
        Caps { id: noteLine; anchors.top: message.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; color: "#555"
               text: app.ratingNote }
        Row {
            id: promoRow
            anchors.top: noteLine.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
            visible: app.promo !== null
            Repeater {
                model: ["q", "r", "b", "n"]
                Rectangle {
                    readonly property string letter: modelData
                    width: 190; height: 110; radius: 14; border.width: 3; border.color: "black"; color: "white"
                    Text { anchors.centerIn: parent; text: app.glyph[app.meWhite ? letter.toUpperCase() : letter]; font.family: "DejaVu Sans"; font.pixelSize: 78 }
                    MouseArea { anchors.fill: parent; onClicked: app.choosePromo(letter) }
                }
            }
        }
        Serif { anchors.top: promoRow.visible ? promoRow.bottom : noteLine.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
                visible: app.promo !== null; font.pixelSize: root.fs(30); color: "#444"; text: root.t("Choose the piece to promote to.") }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 60; anchors.horizontalCenter: parent.horizontalCenter; spacing: 19
            Btn { width: 240; label: root.t("‹ Menu"); onClicked: app.screen = "menu" }
            Btn { width: 240; label: root.t("Retry"); dim: app.board === null; onClicked: { if (app.pz) app.restart() } }
            Btn { width: 240; label: app.finished ? root.t("Next ›") : root.t("Solution"); dim: app.board === null && !app.finished
                  onClicked: app.finished ? app.next() : app.showSolution() }
        }
    }
}

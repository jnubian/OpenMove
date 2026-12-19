import QtQuick
import "FiveLettersLib.js" as FL
Item {
    id: fl
    property string mode: "daily"           // "daily" | "endless"
    property string answer: ""
    property var guesses: []
    property string cur: ""
    property string msg: ""
    property var valid: null
    property int hints: 0                   // hints used in this game (not saved)
    property string hintWord: ""            // the suggested guess while its mark is showing
    property string hintAt: ""
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property int shownStreak: st.lastDay >= FL.dayNumber(new Date()) - 1 ? st.streak : 0
    property var st: ({ played: 0, wins: 0, streak: 0, best: 0, lastDay: -1, dist: [0, 0, 0, 0, 0, 0], dailyKey: "", dailyGuesses: [], eAnswer: "", eGuesses: [] })
    readonly property bool won: guesses.length > 0 && guesses[guesses.length - 1] === answer
    readonly property bool lost: !won && guesses.length >= 6
    readonly property bool over: won || lost
    readonly property var rows: guesses.map(function(g) { return FL.score(g, fl.answer) })
    readonly property var keyState: FL.letterStates(guesses, answer)

    function save() { sys.writeData("fiveletters", JSON.stringify(st)) }
    function load() {
        try { var o = JSON.parse(sys.readData("fiveletters") || "null"); if (o) { for (var k in o) st[k] = o[k]; st = JSON.parse(JSON.stringify(st)) } } catch (e) {}
        var v0 = {}
        FL.answers.forEach(function(w) { v0[w] = 1 })
        valid = v0
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status !== 0 && x.status !== 200) return
            var v = {}
            x.responseText.split("\n").forEach(function(w) { w = w.trim(); if (w.length === 5) v[w] = 1 })
            FL.answers.forEach(function(w) { v[w] = 1 })
            fl.valid = v
        }
        x.open("GET", Qt.resolvedUrl("words/enable1.txt"))
        x.send()    }
    function startDaily() {
        mode = "daily"; var d = new Date(), key = FL.dateKey(d)
        answer = FL.dailyWord(d); cur = ""; msg = ""; hints = 0; hintAt = ""; clearHint()
        guesses = st.dailyKey === key ? st.dailyGuesses.slice() : []
    }
    function startEndless(fresh) {
        mode = "endless"; cur = ""; msg = ""; hints = 0; hintAt = ""; clearHint()
        if (!fresh && st.eAnswer) { answer = st.eAnswer; guesses = st.eGuesses.slice() }
        else { answer = FL.answers[Math.floor(Math.random() * FL.answers.length)]; guesses = [] }
        st.eAnswer = answer; st.eGuesses = guesses.slice(); save()
    }
    function clearHint() { hintWord = ""; hintT.stop() }
    function hint() {
        if (over) return
        var h = FL.hint(guesses, answer, FL.answers)
        if (!h) { msg = root.t("No hint: no word on the list fits the clues"); return }
        var key = mode + ":" + guesses.length
        if (hintAt !== key) { hintAt = key; hints++ }
        hintWord = h.word; hintT.restart()
        msg = guesses.length === 0 ? root.t("Try %1, a good first guess", h.word.toUpperCase())
            : h.left === 1 ? root.t("Try %1. It is the only word fit the clues", h.word.toUpperCase()) : root.t("Try %1. %2 words fit the clues", h.word.toUpperCase(), h.left)
    }
    Timer { id: hintT; interval: 8000; onTriggered: { fl.hintWord = ""; if (!fl.over) fl.msg = "" } }
    function press(c) { if (!over && cur.length < 5) { cur += c; msg = ""; clearHint() } }
    function back() { if (!over && cur.length) { cur = cur.slice(0, -1); msg = ""; clearHint() } }
    function enter() {
        if (over) return
        clearHint()
        if (cur.length < 5) { msg = root.t("Not enough letters"); return }
        if (!valid[cur]) { msg = root.t("Not in the word list"); return }
        guesses = guesses.concat([cur]); cur = ""; msg = ""
        var s = JSON.parse(JSON.stringify(st))
        if (mode === "daily") { s.dailyKey = FL.dateKey(new Date()); s.dailyGuesses = guesses.slice() }
        else { s.eAnswer = answer; s.eGuesses = guesses.slice() }
        if (over) {
            s.played++
            if (won) {
                s.wins++; s.dist[guesses.length - 1]++
                if (mode === "daily") { var dn = FL.dayNumber(new Date()); s.streak = s.lastDay === dn - 1 ? s.streak + 1 : 1; s.lastDay = dn; if (s.streak > s.best) s.best = s.streak }
            } else if (mode === "daily") s.streak = 0
            if (mode === "endless") { s.eAnswer = ""; s.eGuesses = [] }
        }
        st = s; save()
    }
    Component.onCompleted: { load(); startDaily(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(hint) }

    function tileColor(r, c) {
        if (r >= guesses.length) return "white"
        var v = rows[r][c]; return v === 2 ? root.green : v === 1 ? root.amber : "#777"
    }
    AppHeader { id: hd; title: root.t("Five Letters"); note: fl.won && fl.hints > 0 ? (fl.hints === 1 ? root.t("STREAK %1 · 1 HINT", fl.shownStreak) : root.t("STREAK %1 · %2 HINTS", fl.shownStreak, fl.hints)) : root.t("STREAK %1", fl.shownStreak) }
    Row {
        id: modes; anchors.top: hd.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
        Btn { width: 190; height: 80; size: 28; label: root.t("Daily"); filled: fl.mode === "daily"; onClicked: fl.startDaily() }
        Btn { width: 190; height: 80; size: 28; label: root.t("Endless"); filled: fl.mode === "endless"; onClicked: fl.startEndless(false) }
        Btn { width: 190; height: 80; size: 28; label: root.t("New word"); visible: fl.mode === "endless"; dim: !fl.over && fl.guesses.length === 0; onClicked: fl.startEndless(true) }
        Btn { width: 190; height: 80; size: 28; label: root.t("Hint"); visible: fl.hintsOn; dim: fl.over; onClicked: fl.hint() }
    }
    Grid {
        id: grid; anchors.top: modes.bottom; anchors.topMargin: 22; anchors.horizontalCenter: parent.horizontalCenter
        columns: 5; spacing: 10
        Repeater { model: 30
            Rectangle {
                readonly property int r: Math.floor(index / 5)
                readonly property int c: index % 5
                readonly property string ch: r < fl.guesses.length ? fl.guesses[r][c] : (r === fl.guesses.length && !fl.over && c < fl.cur.length ? fl.cur[c] : "")
                readonly property bool hl: fl.hintWord !== "" && r === fl.guesses.length && !fl.over
                readonly property string ghost: hl && ch === "" ? fl.hintWord[c] : ""
                width: 128; height: 128; radius: 10
                color: fl.tileColor(r, c)
                border.width: hl ? 6 : 4; border.color: hl ? root.accent : r < fl.guesses.length ? color : (ch !== "" ? "black" : "#bbb")
                Text { anchors.centerIn: parent; text: (parent.ch !== "" ? parent.ch : parent.ghost).toUpperCase(); font.family: root.sans; font.pixelSize: root.fs(64); font.weight: Font.Bold
                       color: parent.r < fl.guesses.length ? "white" : parent.ch === "" && parent.ghost !== "" ? "#999" : "black" }
            } } }
    PenCells {                                 // write a letter on the board to type it; scribble or swipe left = backspace
        mode: "letter"; x: grid.x; y: grid.y; cellW: grid.width; cellH: grid.height; classSize: 600; testChar: "t"
        onWritten: (c, ch) => fl.press(ch)
        onCleared: (c) => fl.back()
    }
    Text { id: status; anchors.top: grid.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; height: 50
           font.family: root.serif; font.pixelSize: root.fs(38); font.weight: Font.DemiBold
           color: fl.won ? root.green : fl.lost ? root.accent : "#555"
           text: fl.won ? (fl.hints > 0 ? (fl.hints === 1 ? root.t("Solved in %1, 1 hint!", fl.guesses.length) : root.t("Solved in %1, %2 hints!", fl.guesses.length, fl.hints)) : root.t("Solved in %1!", fl.guesses.length)) : fl.lost ? root.t("The word was %1", fl.answer.toUpperCase())
               : fl.msg !== "" ? fl.msg : fl.mode === "daily" ? root.t("Today's word · guess %1 of 6", fl.guesses.length + 1) : root.t("Endless · guess %1 of 6", fl.guesses.length + 1) }
    Column {
        anchors.bottom: parent.bottom; spacing: 8; anchors.horizontalCenter: parent.horizontalCenter
        Repeater { model: ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
            Row { readonly property int ri: index; spacing: 8; anchors.horizontalCenter: parent.horizontalCenter
                Btn { visible: parent.ri === 2; width: 124; height: 100; size: 26; label: root.t("Enter"); filled: fl.cur.length === 5; onClicked: fl.enter() }
                Repeater { model: modelData.split("")
                    Rectangle {
                        readonly property int ks: fl.keyState[modelData] === undefined ? -1 : fl.keyState[modelData]
                        width: 76; height: 100; radius: 12
                        color: ks === 2 ? root.green : ks === 1 ? root.amber : ks === 0 ? "#777" : "white"
                        border.width: 3; border.color: ks === 0 ? "#777" : ks < 0 ? "black" : color
                        Text { anchors.centerIn: parent; text: modelData.toUpperCase(); font.family: root.sans; font.pixelSize: root.fs(38); font.weight: Font.DemiBold
                               color: parent.ks >= 0 ? "white" : "black" }
                        MouseArea { anchors.fill: parent; onClicked: fl.press(modelData) } } }
                Btn { visible: parent.ri === 2; width: 124; height: 100; size: 40; label: "←"; onClicked: fl.back() }
            } }
    }
}

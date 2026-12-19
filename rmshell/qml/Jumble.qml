import QtQuick
import "Jumble.js" as J
Item {
    id: jb
    property var words: []          // the six target words of this round
    property int at: 0              // index of the current word
    property var scr: []            // scrambled letters of the current word
    property var picked: []         // indices into scr, in the order tapped
    property var results: []        // per finished word: 0 skipped, 1 solved, 2 solved with a hint
    property int score: 0
    property bool hinted: false
    property int hints: 0           // hints used this round
    property string hintKey: ""     // hint already counted
    property int hintTile: -1       // scrambled tile to tap next (marked while the hint shows)
    property int hintSlot: -1       // answer slot it goes into, or the wrong slot to empty
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property bool over: false
    // msg stays English (its start picks the colour below); it is translated where it is shown.
    // t: "Tap the letters in order to spell the word"
    // t: "Correct! +%1"
    // t: "Not quite. Tap a letter in the answer to remove it, or Clear"
    // t: "Reshuffled"
    // t: "Letter %1 is wrong. Tap it to take it out"
    // t: "Letter %1 is wrong. Tap it to take it out · solving now scores 5"
    // t: "Next letter: %1"
    // t: "Next letter: %1 · solving now scores 5"
    // t: "Skipped: the word was %1"
    property string msg: "Tap the letters in order to spell the word"
    property int best: 0
    property int rounds: 0
    readonly property string cw: words.length > at ? words[at] : ""
    readonly property string answer: picked.map(function(i) { return scr[i] }).join("")

    function save() { sys.writeData("jumble", JSON.stringify({ best: best, rounds: rounds })) }
    function scramble() { scr = J.scramble(cw, Math.random); picked = []; clearHint() }
    function newRound() {
        words = J.pick(6, Math.random); at = 0; score = 0; results = []; over = false; hints = 0; hintKey = ""; hinted = false
        msg = "Tap the letters in order to spell the word"; scramble()
    }
    function advance() {
        at++
        if (at >= words.length) {
            over = true; rounds++; if (score > best) best = score; save(); return
        }
        hinted = false; scramble()
    }
    function tap(i) {
        if (over || picked.indexOf(i) >= 0 || picked.length >= cw.length) return
        clearHint()
        picked = picked.concat([i]); msg = ""
        if (picked.length === cw.length) {
            if (answer === cw) {
                var pts = hinted ? 5 : 10
                score += pts; results = results.concat([hinted ? 2 : 1])
                msg = "Correct! +" + pts
                advance()
            } else {
                msg = "Not quite. Tap a letter in the answer to remove it, or Clear"
            }
        }
    }
    function untap(k) {
        if (over || k >= picked.length) return
        clearHint()
        var p = picked.slice(); p.splice(k, 1); picked = p; msg = ""
    }
    function clear() { if (!over) { picked = []; msg = ""; clearHint() } }
    function shuffle() { if (!over) { scramble(); msg = "Reshuffled" } }
    function clearHint() { hintTile = -1; hintSlot = -1; hintT.stop() }
    function hint() {
        if (over) return
        var h = J.hint(cw, scr, picked)
        if (!h) return
        var key = at + ":" + picked.join(",")
        if (hintKey !== key) { hintKey = key; hints++ }
        var first = !hinted
        hinted = true
        hintSlot = h.slot; hintTile = h.wrong ? -1 : h.tile; hintT.restart()
        msg = (h.wrong ? "Letter " + (h.slot + 1) + " is wrong. Tap it to take it out" : "Next letter: " + h.letter.toUpperCase())
            + (first ? " · solving now scores 5" : "")
    }
    Timer { id: hintT; interval: 8000; onTriggered: { jb.clearHint(); jb.msg = "" } }
    function skip() {
        if (over) return
        results = results.concat([0]); msg = "Skipped: the word was " + cw.toUpperCase()
        advance()
    }

    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("jumble") || "null"); if (o) { best = o.best || 0; rounds = o.rounds || 0 } } catch (e) {}
        newRound()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(hint)
    }

    AppHeader { id: hd; title: root.t("Jumble"); note: root.t("BEST %1 · ROUNDS %2", jb.best, jb.rounds) }

    // Round summary
    Item {
        visible: jb.over
        anchors.fill: parent; anchors.topMargin: hd.height
        Serif { y: 150; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(64); font.weight: Font.DemiBold; text: root.t("Round over") }
        Serif { y: 260; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(56)
                color: jb.score >= jb.best && jb.score > 0 ? "#178a3c" : "black"
                text: jb.score >= jb.best && jb.score > 0 ? root.t("Score %1 of 60 · new best", jb.score) : root.t("Score %1 of 60", jb.score) }
        Caps { y: 350; width: 858; horizontalAlignment: Text.AlignHCenter; text: jb.hints > 0 ? (jb.hints === 1 ? root.t("Best %1 · %2 rounds played · 1 hint used", jb.best, jb.rounds) : root.t("Best %1 · %2 rounds played · %3 hints used", jb.best, jb.rounds, jb.hints)) : root.t("Best %1 · %2 rounds played", jb.best, jb.rounds); color: "#777" }
        Column {
            y: 470; width: 858; spacing: 18
            Repeater {
                model: jb.results.length
                Serif {
                    width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(40)
                    readonly property int res: jb.results[index]
                    color: res === 0 ? "#999" : res === 2 ? root.amber : "black"
                    text: res === 0 ? root.t("%1  skipped", jb.words[index].toUpperCase()) : res === 2 ? root.t("%1  solved with a hint", jb.words[index].toUpperCase()) : root.t("%1  solved", jb.words[index].toUpperCase())
                }
            }
        }
        Btn { y: 1380; width: 858; label: root.t("Play again"); filled: true; onClicked: jb.newRound() }
    }

    Item {
        visible: !jb.over
        anchors.fill: parent; anchors.topMargin: hd.height

        Caps { y: 30; width: 858; horizontalAlignment: Text.AlignHCenter
               text: root.t("WORD %1 OF %2 · SCORE %3", jb.at + 1, jb.words.length, jb.score) }
        Row {
            y: 80; x: (858 - width) / 2; spacing: 16
            Repeater {
                model: jb.words.length
                Rectangle {
                    width: 30; height: 30; radius: 15
                    readonly property int res: index < jb.results.length ? jb.results[index] : -1
                    color: res === 1 ? root.green : res === 2 ? root.amber : res === 0 ? "#bbb" : "white"
                    border.width: index === jb.at ? 5 : 3; border.color: index === jb.at ? root.accent : "black"
                }
            }
        }

        // answer slots
        Row {
            y: 170; x: (858 - width) / 2; spacing: 8
            Repeater {
                model: jb.cw.length
                Rectangle {
                    width: 96; height: 110; radius: 12
                    readonly property bool filled: jb.picked.length > index
                    readonly property bool hl: jb.hintSlot === index
                    color: filled ? "black" : "white"; border.width: hl ? 8 : 3; border.color: hl ? root.accent : filled ? "black" : "#999"
                    Text {
                        anchors.centerIn: parent; visible: parent.filled
                        text: parent.filled ? jb.scr[jb.picked[index]].toUpperCase() : ""
                        font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(56); color: "white"
                    }
                    MouseArea { anchors.fill: parent; onClicked: jb.untap(index) }
                }
            }
        }

        Serif {
            id: info; y: 310; width: 820; x: 19; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(32); color: jb.msg.indexOf("Correct") === 0 ? "#178a3c" : jb.msg.indexOf("Not quite") === 0 ? root.accent : "#555"
            text: root.t(jb.msg)
        }

        // scrambled tiles
        Row {
            y: 430; x: (858 - width) / 2; spacing: 8
            Repeater {
                model: jb.scr
                Rectangle {
                    width: 96; height: 110; radius: 12
                    readonly property bool used: jb.picked.indexOf(index) >= 0
                    readonly property bool hl: jb.hintTile === index
                    color: used ? "#e4e4e4" : "white"; border.width: hl ? 8 : 3; border.color: hl ? root.accent : used ? "#bbb" : "black"
                    Text {
                        anchors.centerIn: parent; text: modelData.toUpperCase()
                        font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(56)
                        color: parent.used ? "#bbb" : "black"
                    }
                    MouseArea { anchors.fill: parent; onClicked: jb.tap(index) }
                }
            }
        }

        Row {
            y: 600; x: (858 - width) / 2; spacing: 19
            Btn { width: 200; label: root.t("Clear"); size: 30; dim: jb.picked.length === 0; onClicked: jb.clear() }
            Btn { width: 200; label: root.t("Hint"); size: 30; visible: jb.hintsOn; onClicked: jb.hint() }
            Btn { width: 200; label: root.t("Shuffle"); size: 30; onClicked: jb.shuffle() }
            Btn { width: 200; label: root.t("Skip"); size: 30; onClicked: jb.skip() }
        }
    }
}

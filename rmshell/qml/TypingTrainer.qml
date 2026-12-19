import QtQuick
import "TypingTrainer.js" as T
Item {
    id: tt
    property string mode: "passage"       // "passage" or "words"
    property int pIdx: -1                 // last passage index shown
    property string target: ""
    property string typed: ""
    property bool started: false
    property bool finished: false
    property real t0: 0
    property int keys: 0                  // keystrokes typed (including backspaced ones)
    property int errs: 0                  // keystrokes that did not match the target
    property int lastWpm: 0
    property int lastAcc: 0
    property bool newBest: false
    property var bests: ({ passage: 0, words: 0 })
    property int runs: 0
    readonly property string marked: T.markup(target, typed)
    readonly property int bestNow: bests[mode] || 0

    function save() { sys.writeData("typingtrainer", JSON.stringify({ bests: bests, runs: runs })) }
    function fresh() {
        if (mode === "passage") {
            var i = Math.floor(Math.random() * T.PASSAGES.length)
            if (T.PASSAGES.length > 1 && i === pIdx) i = (i + 1) % T.PASSAGES.length
            pIdx = i; target = T.PASSAGES[i]
        } else {
            target = T.wordTarget(T.wordLists(sys.readData("words")).pool, 12, Math.random)
        }
        typed = ""; started = false; finished = false; keys = 0; errs = 0; newBest = false
        kb.text = ""
    }
    function setMode(m) { if (mode !== m) { mode = m; fresh() } }
    function input(t) {
        if (finished) return
        if (t.length > target.length) { kb.text = t.slice(0, target.length); return }
        if (t.length > typed.length) {
            if (!started) { started = true; t0 = Date.now() }
            for (var i = typed.length; i < t.length; i++) {
                keys++
                if (t[i].toLowerCase() !== target[i].toLowerCase()) errs++
            }
        }
        typed = t
        if (t.length === target.length && T.wrongCount(target, t) === 0) finish()
    }
    function finish() {
        finished = true
        var ms = Date.now() - t0
        lastWpm = T.wpm(target.length, ms)
        lastAcc = T.accuracy(keys, errs)
        runs++
        newBest = lastWpm > (bests[mode] || 0)
        if (newBest) { var b = { passage: bests.passage, words: bests.words }; b[mode] = lastWpm; bests = b }
        save()
    }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("typingtrainer") || "null"); if (o) { bests = o.bests || bests; runs = o.runs || 0 } } catch (e) {}
        fresh()
    }

    AppHeader { id: hd; title: root.t("Typing"); note: root.t("BEST %1 WPM · %2 RUNS", tt.bestNow, tt.runs) }

    Row {
        id: modes
        y: hd.y + hd.height + 16; x: 19; spacing: 19
        Btn { width: 400; label: root.t("Passages"); size: 30; filled: tt.mode === "passage"; onClicked: tt.setMode("passage") }
        Btn { width: 400; label: root.t("Random words"); size: 30; filled: tt.mode === "words"; onClicked: tt.setMode("words") }
    }

    Caps {
        y: modes.y + 120; width: 858; horizontalAlignment: Text.AlignHCenter
        font.pixelSize: root.fs(20); font.letterSpacing: 2
        text: root.t("%1 OF %2 · %3 WRONG NOW · %4 MISTAKES", tt.typed.length, tt.target.length, T.wrongCount(tt.target, tt.typed), tt.errs)
        color: "#777"
    }

    Text {
        id: body
        x: 39; y: modes.y + 170; width: 780
        textFormat: Text.StyledText; wrapMode: Text.WordWrap
        font.family: root.serif; font.pixelSize: root.fs(46)
        lineHeightMode: Text.ProportionalHeight; lineHeight: 1.25
        text: tt.marked
    }

    Serif {
        id: hint
        visible: !tt.finished
        y: 1030; width: 820; x: 19; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(30); color: "#666"
        text: root.t("Type it exactly as shown. Capitals do not matter. Use ← to fix red letters.")
    }

    Item {
        visible: tt.finished
        x: 0; y: 640; width: 858; height: 400
        Serif { y: 0; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(96); font.weight: Font.DemiBold
                color: tt.newBest ? "#178a3c" : "black"; text: root.t("%1 WPM", tt.lastWpm) }
        Serif { y: 110; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(44)
                text: root.t("%1% accurate · %2 wrong keystrokes", tt.lastAcc, tt.errs) }
        Caps { y: 190; width: 858; horizontalAlignment: Text.AlignHCenter; color: tt.newBest ? "#178a3c" : "#777"
               text: tt.newBest ? root.t("New personal best") : root.t("Personal best %1 WPM", tt.bestNow) }
        Btn { y: 300; width: 858; label: root.t("Next text"); filled: true; onClicked: tt.fresh() }
    }

    Keyboard {
        id: kb
        anchors.bottom: parent.bottom
        onTextChanged: tt.input(text)
        onEnter: { if (tt.finished) tt.fresh() }
        onHide: {}
    }
}

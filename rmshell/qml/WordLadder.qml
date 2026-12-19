import QtQuick
import "WordLadderLib.js" as W
Item {
    id: wl
    property int len: 4                   // word length: 3, 4 or 5
    property var prep: null               // {arr, set} for words of length `len`
    property var puz: null                // {start, target, path}
    property var steps: []                // words typed/hinted after the start word
    property bool solved: false
    property bool hinted: false
    property int hints: 0                 // hints used on this ladder (not saved)
    property string hintFor: ""           // step already counted as a hint
    property string hintNext: ""          // suggested next word while its mark shows
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property int solvedCount: 0
    property int perfect: 0               // solved in the fewest possible steps, no hints
    property string msg: root.t("Change one letter at a time to reach the goal")
    readonly property var rows: puz ? [puz.start].concat(steps) : []
    readonly property int shownStart: Math.max(0, rows.length - 8)
    readonly property int boxW: len === 3 ? 120 : len === 4 ? 96 : 80
    readonly property int optimal: puz ? puz.path.length - 1 : 0

    function save() {
        sys.writeData("wordladder", JSON.stringify({ len: len, puz: puz, steps: steps, solved: solvedCount,
                                                     perfect: perfect, won: solved, hinted: hinted }))
    }
    function ensurePrep() {
        if (!prep || prep.len !== len) {
            var p = W.prepare(sys.readData("words") || "", len)
            p.len = len; prep = p
        }
        return prep.arr.length > 0
    }
    function newPuzzle() {
        if (!ensurePrep()) { msg = root.t("Word list unavailable"); return }
        var g = W.generate(prep, 3, len === 3 ? 4 : 6, Math.random)
        if (!g) { msg = root.t("Could not build a puzzle, try again"); return }
        puz = g; steps = []; solved = false; hinted = false; hints = 0; hintFor = ""; clearHint()
        msg = root.t("Start at %1, reach %2", g.start.toUpperCase(), g.target.toUpperCase())
        save()
    }
    function cur() { return rows.length ? rows[rows.length - 1] : "" }
    function finish(wasHinted) {
        solved = true; hinted = wasHinted; solvedCount++
        var n = steps.length
        if (!wasHinted && n === optimal) perfect++
        msg = (n === 1 ? root.t("Solved in 1 step. Fewest possible: %1.", optimal) : root.t("Solved in %1 steps. Fewest possible: %2.", n, optimal)) + (hints > 0 ? " " + (hints === 1 ? root.t("1 hint used.") : root.t("%1 hints used.", hints)) : "")
        save()
    }
    // Returns true when the word was accepted onto the ladder.
    function tryWord(w) {
        if (solved) { msg = root.t("Solved. Tap New for another ladder"); return false }
        if (!w.length) return false
        if (w.length !== len) { msg = root.t("Words have %1 letters", len); return false }
        if (!/^[a-z]+$/.test(w)) { msg = root.t("Letters only, please"); return false }
        if (W.diff(cur(), w) !== 1) { msg = root.t("Change exactly one letter from %1", cur().toUpperCase()); return false }
        if (rows.indexOf(w) >= 0) { msg = root.t("%1 is already on the ladder", w.toUpperCase()); return false }
        if (!prep || !prep.set[w]) { msg = root.t("%1 is not in the word list", w.toUpperCase()); return false }
        clearHint()
        steps = steps.concat([w])
        if (w === puz.target) finish(hinted)
        else { msg = root.t("Good. Keep going"); save() }
        return true
    }
    function clearHint() { hintNext = ""; hintT.stop() }
    function hint() {
        if (solved || !puz) return
        var used = {}
        rows.forEach(function(r) { used[r] = true })
        var w = W.nextStep(cur(), puz.target, prep.set, used, 8)
        if (!w) { msg = root.t("No hint from here. Try Undo"); return }
        var key = cur() + ">" + w
        if (hintFor !== key) { hintFor = key; hints++ }
        hinted = true; hintNext = w; hintT.restart()
        msg = root.t("Try %1: change one letter of %2", w.toUpperCase(), cur().toUpperCase())
        save()
    }
    Timer { id: hintT; interval: 8000; onTriggered: wl.hintNext = "" }
    function undo() {
        if (solved || !steps.length) return
        steps = steps.slice(0, -1); msg = root.t("Undone"); clearHint(); save()
    }
    function cycleLength() {
        len = len === 3 ? 4 : len === 4 ? 5 : 3
        prep = null; newPuzzle()
    }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(hint)
        try {
            var o = JSON.parse(sys.readData("wordladder") || "null")
            if (o && o.puz && o.len) {
                len = o.len; solvedCount = o.solved || 0; perfect = o.perfect || 0
                puz = o.puz; steps = o.steps || []; solved = !!o.won; hinted = !!o.hinted
                if (ensurePrep()) { msg = solved ? root.t("Solved. Tap New for another ladder") : root.t("Keep going from %1", cur().toUpperCase()); return }
            }
        } catch (e) {}
        newPuzzle()
    }

    AppHeader { id: hd; title: root.t("Word Ladder"); note: root.t("%1 SOLVED", wl.solvedCount) }

    Text {
        id: goal
        y: hd.y + hd.height + 26; width: 858; horizontalAlignment: Text.AlignHCenter
        font.family: root.serif; font.pixelSize: root.fs(52); font.weight: Font.DemiBold
        textFormat: Text.StyledText
        text: wl.puz ? wl.puz.start.toUpperCase() + "  <font color=\"#d4141c\">→  " + wl.puz.target.toUpperCase() + "</font>" : ""
    }

    Repeater {
        model: wl.rows.slice(wl.shownStart)
        Row {
            id: rowItem
            readonly property int absIdx: wl.shownStart + index
            readonly property string prevWord: absIdx > 0 ? wl.rows[absIdx - 1] : ""
            readonly property bool last: absIdx === wl.rows.length - 1
            readonly property bool atGoal: wl.solved && last
            y: 220 + index * 88
            x: (858 - width) / 2
            spacing: 12
            Repeater {
                model: modelData.split("")
                Rectangle {
                    width: wl.boxW; height: 76; radius: 8
                    readonly property bool changed: rowItem.prevWord !== "" && rowItem.prevWord[index] !== modelData
                    color: rowItem.atGoal ? "#d6eedc" : rowItem.absIdx === 0 ? "#eeeeee" : "white"
                    border.width: 3; border.color: rowItem.last ? "black" : "#999"
                    Text {
                        anchors.centerIn: parent; text: modelData.toUpperCase()
                        font.family: root.serif; font.pixelSize: root.fs(54); font.weight: Font.DemiBold
                        color: changed ? root.accent : "black"
                    }
                }
            }
        }
    }

    Row {
        id: inputRow
        anchors.bottom: info.top; anchors.bottomMargin: 10; x: (858 - width) / 2; spacing: 12
        Repeater {
            model: wl.len
            Rectangle {
                readonly property bool hl: wl.hintNext !== ""
                readonly property bool ghost: hl && kb.text.length <= index
                width: wl.boxW; height: 76; radius: 8; color: "white"
                border.width: hl ? 6 : 3; border.color: hl ? root.accent : kb.text.length > index ? "black" : "#bbb"
                Text {
                    anchors.centerIn: parent; text: kb.text.length > index ? kb.text[index].toUpperCase() : ghost ? wl.hintNext[index].toUpperCase() : ""
                    font.family: root.serif; font.pixelSize: root.fs(54); font.weight: Font.DemiBold
                    color: parent.ghost ? (wl.hintNext[index] !== wl.cur()[index] ? root.accent : "#999") : "black"
                }
            }
        }
    }

    PenCells {                                 // write a letter in an input box; scribble over a box to clear it
        mode: "letter"; x: inputRow.x; y: inputRow.y - 22; cellsX: wl.len; cellW: wl.boxW + 12; cellH: 120; classSize: 90; testChar: "t"
        onWritten: (c, ch) => { var t = kb.text, i = Math.min(c, t.length); kb.text = t.slice(0, i) + ch + t.slice(i + 1) }
        onCleared: (c) => { var t = kb.text; if (c < t.length) kb.text = t.slice(0, c) + t.slice(c + 1) }
    }

    Serif {
        id: info
        anchors.bottom: btns.top; anchors.bottomMargin: 8; width: 820; x: 19; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(30); color: wl.solved ? "#178a3c" : "#555"; text: wl.msg
    }

    Row {
        id: btns
        y: kb.y - 96 - 14; x: (858 - width) / 2; spacing: 19
        Btn { width: 200; label: root.t("Length %1", wl.len); size: 28; onClicked: wl.cycleLength() }
        Btn { width: 200; label: root.t("Hint"); size: 30; visible: wl.hintsOn; dim: wl.solved; onClicked: wl.hint() }
        Btn { width: 200; label: root.t("Undo"); size: 30; dim: wl.solved || wl.steps.length === 0; onClicked: wl.undo() }
        Btn { width: 200; label: root.t("New"); size: 30; filled: wl.solved; onClicked: wl.newPuzzle() }
    }

    Keyboard {
        id: kb
        anchors.bottom: parent.bottom
        onTextChanged: { if (text.length > wl.len) text = text.slice(0, wl.len) }
        onEnter: { if (wl.tryWord(text.trim().toLowerCase())) text = "" }
        onHide: {}
    }
}

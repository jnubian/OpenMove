import QtQuick
import "Cryptogram.js" as C
Item {
    id: cg
    property int qi: -1                 // index into C.QUOTES
    property string ckey: ""            // 26-letter cipher key: ckey[plain] = cipher letter
    property var guess: []              // 26 entries: cipher index -> plain letter guessed ("" = empty)
    property int sel: -1                // selected cipher letter index, -1 = none
    property bool checked: false        // wrong guesses are shown in red after Check
    property bool hinted: false         // a hint was used on this quote
    property bool won: false
    property int hints: 0               // hints used on this quote (not saved)
    property int hintCi: -1             // cipher letter revealed by the last hint (ringed while the mark shows)
    property string hintMsg: ""
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property var seen: []               // quote indices already played
    property int solvedCount: 0
    property int perfect: 0             // solved without hints
    readonly property string enc: qi >= 0 && ckey.length === 26 ? C.encrypt(C.QUOTES[qi][0], ckey) : ""
    readonly property var inv: ckey.length === 26 ? C.inverse(ckey) : []
    readonly property var words: C.layout(enc)
    readonly property var sc: enc ? C.score(enc, ckey, guess) : { ok: 0, total: 0 }
    readonly property var cur: C.QUOTES[qi] ? C.QUOTES[qi] : ["", ""]

    function save() {
        sys.writeData("cryptogram", JSON.stringify({ seen: seen, solved: solvedCount, perfect: perfect,
                                                     qi: qi, key: ckey, guess: guess, hinted: hinted, won: won }))
    }
    function load() {
        try {
            var o = JSON.parse(sys.readData("cryptogram") || "null")
            if (!o) return false
            seen = o.seen || []; solvedCount = o.solved || 0; perfect = o.perfect || 0
            if (o.key && o.key.length === 26 && o.qi >= 0 && o.guess && o.guess.length === 26) {
                qi = o.qi; ckey = o.key; guess = o.guess; hinted = !!o.hinted; won = !!o.won
                return true
            }
        } catch (e) {}
        return false
    }
    function newQuote() {
        var i = C.pickIndex(seen, Math.random)
        if (i < 0) { seen = []; i = C.pickIndex([], Math.random) }
        seen = seen.concat([i])
        qi = i; ckey = C.randomKey(Math.random)
        var g = []; for (var k = 0; k < 26; k++) g.push("")
        guess = g; sel = -1; checked = false; hinted = false; won = false; hints = 0; clearHint()
        save()
    }
    function apply(g) {
        guess = g; checked = false
        var s = C.score(enc, ckey, g)
        if (!won && s.ok === s.total) { won = true; solvedCount++; if (!hinted) perfect++; sel = -1 }
        save()
    }
    function select(ci) { if (ci >= 0 && !won) { sel = ci; clearHint() } }
    function setLetter(p) {
        if (won || sel < 0) return
        clearHint()
        var g = guess.slice(); g[sel] = p; apply(g)
    }
    function clearSel() {
        if (won || sel < 0) return
        clearHint()
        var g = guess.slice(); g[sel] = ""; apply(g)
    }
    function clearHint() { hintCi = -1; hintMsg = ""; hintT.stop() }
    function hint() {
        if (won || !enc) return
        var t = C.hintLetter(enc, inv, guess)
        if (t < 0) return
        hints++; hinted = true; sel = t
        var g = guess.slice(); g[t] = inv[t]; apply(g)
        if (won) return
        hintCi = t; hintMsg = root.t("Revealed: every %1 is %2. It is the most common letter left", C.L[t], inv[t])
        hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: cg.clearHint() }
    function checkAnswer() { if (!won) checked = true }

    Component.onCompleted: { if (!load() || qi < 0) newQuote(); else save(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(hint) }

    AppHeader { id: hd; title: root.t("Cryptogram"); note: root.t("%1 SOLVED · %2", cg.solvedCount, cg.won && cg.hints > 0 ? (cg.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", cg.hints)) : root.t("%1 UNAIDED", cg.perfect)) }

    Flow {
        id: qf
        x: 29; y: hd.y + hd.height + 30; width: 800; spacing: 18
        Repeater {
            model: cg.words
            Row {
                spacing: 3
                Repeater {
                    model: modelData
                    Item {
                        id: cell
                        readonly property var c: modelData
                        readonly property int ci: modelData.ci
                        readonly property bool isLetter: ci >= 0
                        readonly property string g: isLetter && cg.guess.length === 26 ? cg.guess[ci] : ""
                        readonly property bool wrong: cg.checked && isLetter && g !== "" && g !== cg.inv[ci]
                        width: isLetter ? 44 : 22; height: 112
                        Rectangle { anchors.fill: parent; anchors.margins: 1; radius: 6; visible: cell.isLetter && cell.ci === cg.sel
                                    color: "#cfe0f7" }
                        Rectangle { anchors.fill: parent; anchors.margins: 1; radius: 6; visible: cell.isLetter && cell.ci === cg.hintCi
                                    color: "transparent"; border.width: 5; border.color: root.accent }
                        Text {
                            visible: cell.isLetter; anchors.horizontalCenter: parent.horizontalCenter; y: 2
                            text: cell.c.ch; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; color: "#666"
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter; y: cell.isLetter ? 34 : 44
                            text: cell.isLetter ? cell.g : cell.c.ch
                            font.family: root.serif; font.pixelSize: root.fs(cell.isLetter ? 56 : 40); font.weight: Font.DemiBold
                            color: cg.won && cell.isLetter ? "#178a3c" : cell.wrong ? root.accent : "black"
                        }
                        Rectangle { visible: cell.isLetter; x: 3; width: parent.width - 6; y: 104; height: 4; color: "black" }
                        MouseArea { anchors.fill: parent; enabled: cell.isLetter; onClicked: cg.select(cell.ci) }
                    }
                }
            }
        }
    }

    PenCells {                                 // write the plain letter over a code letter
        mode: "letter"; x: qf.x; y: qf.y; width: qf.width; height: qf.height; cellW: 44; cellH: 112; classSize: 80; joinMargin: 30; testChar: "e"
        function cellOf(row, cell) { return { i: cell.ci, x: row.x + cell.x, y: row.y + cell.y, w: cell.width, h: cell.height } }
        locate: function (px, py) {
            var row = qf.childAt(px, py)
            var cell = row ? row.childAt(px - row.x, py - row.y) : null
            return cell && cell.isLetter ? cellOf(row, cell) : null
        }
        rectOf: function (ci) {
            for (var r = 0; r < qf.children.length; r++) { var row = qf.children[r]
                for (var k = 0; k < row.children.length; k++) { var cell = row.children[k]; if (cell.isLetter && cell.ci === ci) return cellOf(row, cell) } }
            return { i: ci, x: 0, y: 0, w: 44, h: 112 }
        }
        testPick: function () { for (var i = 0; i < cg.words.length; i++) for (var k = 0; k < cg.words[i].length; k++) if (cg.words[i][k].ci >= 0) return [cg.words[i][k].ci]; return [] }
        onTapped: (c) => cg.select(c)
        onWritten: (c, ch) => { cg.select(c); cg.setLetter(ch.toUpperCase()) }
        onCleared: (c) => { cg.select(c); cg.clearSel() }
    }

    Serif {
        id: status
        anchors.bottom: grid.top; anchors.bottomMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
        width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36)
        color: cg.won ? "#178a3c" : "#555"
        text: cg.won ? (cg.hints > 0 ? (cg.hints === 1 ? root.t("Solved, %1. 1 hint used.", cg.cur[1]) : root.t("Solved, %1. %2 hints used.", cg.cur[1], cg.hints)) : cg.hinted ? root.t("Solved, %1.", cg.cur[1]) : root.t("Solved, %1. No hints used.", cg.cur[1]))
            : cg.hintMsg !== "" ? cg.hintMsg
            : cg.checked ? root.t("%1 of %2 letters correct", cg.sc.ok, cg.sc.total)
            : cg.sel >= 0 ? root.t("Now tap the plain letter for the selected code")
            : root.t("Tap a code letter above, then its plain letter below")
    }

    Grid {
        id: grid
        anchors.bottom: btns.top; anchors.bottomMargin: 20; anchors.horizontalCenter: parent.horizontalCenter
        columns: 7; spacing: 10
        Repeater {
            model: "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")
            Btn {
                width: 114; height: 84; size: 34; label: modelData
                filled: cg.sel >= 0 && cg.guess.length === 26 && cg.guess[cg.sel] === modelData
                dim: cg.won
                onClicked: cg.setLetter(modelData)
            }
        }
    }

    Row {
        id: btns
        anchors.bottom: parent.bottom; anchors.bottomMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; spacing: 19
        Btn { width: 200; label: root.t("Check"); size: 30; onClicked: cg.checkAnswer() }
        Btn { width: 200; label: root.t("Hint"); size: 30; visible: cg.hintsOn; dim: cg.won; onClicked: cg.hint() }
        Btn { width: 200; label: root.t("Clear"); size: 30; dim: cg.won || cg.sel < 0; onClicked: cg.clearSel() }
        Btn { width: 200; label: root.t("Next quote"); size: 30; filled: cg.won; onClicked: cg.newQuote() }
    }
}

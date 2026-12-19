import QtQuick
import "Ghost.js" as G
Item {
    id: gh
    property var idx: null                // {arr, set} word index, built on first use
    property string frag: ""              // the letters on the table this round
    property string turn: "you"           // whose move it is while the round is live
    property string loser: ""             // "you" or "tablet" once a round is lost
    property bool roundOver: false
    property bool over: false             // match finished
    property int youL: 0                  // letters you have collected (G H O S T)
    property int tabL: 0
    property int wins: 0
    property int losses: 0
    property var history: []              // recent round results, newest first
    property int hints: 0                 // hints used this match (not saved)
    property string hintKey: ""
    property string hintLetter: ""        // suggested letter while its key is ringed
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property string msg: root.t("Add a letter. Never complete a word of four or more letters")
    readonly property string spell: "GHOST"

    function save() { sys.writeData("ghost", JSON.stringify({ wins: wins, losses: losses })) }
    property bool loading: true           // word list still being read
    function ensure() {
        if (idx) return idx.arr.length > 0
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            var txt = (x.status === 0 || x.status === 200) ? x.responseText : ""
            Qt.callLater(function() {
                gh.idx = G.build(txt); gh.loading = false
                gh.msg = gh.idx.arr.length > 0 ? gh.startMsg : root.t("Word list unavailable")
                if (gh.pendingHint) Qt.callLater(gh.hint)
            })
        }
        x.open("GET", Qt.resolvedUrl("words/enable1.txt"))
        x.send()
        return false
    }
    property bool pendingHint: false
    readonly property string startMsg: root.t("Add a letter. Never complete a word of four or more letters")
    function endRound(who, text) {
        loser = who; roundOver = true; turn = ""
        if (who === "you") youL++; else tabL++
        history = [text].concat(history).slice(0, 4)
        msg = text
        if (youL >= 5 || tabL >= 5) {
            over = true
            if (youL >= 5) { losses++; msg = root.t("%1. You spell GHOST and lose the match", text) }
            else { wins++; msg = root.t("%1. Tablet spells GHOST. You win the match!", text) }
            save()
        }
    }
    function tabletTurn() {
        var c = G.tabletLetter(idx, frag, Math.random)
        if (!c) { endRound("tablet", root.t("Tablet has no safe letter. You win the round")); return }
        frag = frag + c
        msg = root.t("Tablet played %1. Your move", c.toUpperCase())
        turn = "you"
    }
    function play(c) {
        if (loading || over || roundOver || turn !== "you") return
        clearHint()
        var nf = frag + c
        if (!G.isPrefix(idx, nf)) { endRound("you", root.t("%1 starts no word, so you lose the round", nf.toUpperCase())); return }
        if (G.completes(idx, nf)) { endRound("you", root.t("%1 is a word, so you lose the round", nf.toUpperCase())); return }
        frag = nf
        tabletTurn()
    }
    function clearHint() { hintLetter = ""; hintT.stop() }
    function hint() {
        if (loading) return
        if (over || roundOver || turn !== "you") return
        var h = G.hint(idx, frag)
        if (!h) { msg = root.t("No hint: no safe letter here. Any letter you add loses the round"); return }
        var key = frag + ">" + h.letter
        if (hintKey !== key) { hintKey = key; hints++ }
        hintLetter = h.letter; hintT.restart()
        msg = h.left === 0 ? root.t("Play %1. It is safe and leaves the tablet no safe reply", h.letter.toUpperCase())
            : h.left === 1 ? root.t("Play %1. It is safe and leaves the tablet one safe reply", h.letter.toUpperCase())
            : root.t("Play %1. It is safe and leaves the tablet %2 safe replies", h.letter.toUpperCase(), h.left)
    }
    Timer { id: hintT; interval: 8000; onTriggered: gh.hintLetter = "" }
    function nextRound() {
        if (over) { newMatch(); return }
        if (!roundOver) return
        // The player who lost the last round starts the next one.
        var who = loser
        clearHint()
        frag = ""; roundOver = false; loser = ""; turn = who
        msg = root.t("Add a letter. Never complete a word of four or more letters")
        if (who === "tablet") tabletTurn()
    }
    function newMatch() {
        hints = 0; hintKey = ""; clearHint()
        youL = 0; tabL = 0; over = false; roundOver = false; frag = ""; history = []; turn = "you"; loser = ""
        msg = loading ? root.t("Loading words…") : root.t("New match. %1", startMsg)
    }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("ghost") || "null"); if (o) { wins = o.wins || 0; losses = o.losses || 0 } } catch (e) {}
        newMatch()
        ensure()
        if (startPage.indexOf("#hint") >= 0) pendingHint = true
    }

    AppHeader { id: hd; title: root.t("Ghost"); note: root.t("%1 W · %2 L", gh.wins, gh.losses) + (gh.over && gh.youL < 5 && gh.hints > 0 ? " · " + (gh.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", gh.hints)) : "") }

    Column {
        y: hd.y + hd.height + 26; x: 60; width: 738; spacing: 18
        Row {
            spacing: 30
            Caps { width: 200; text: root.t("YOU"); anchors.verticalCenter: parent.verticalCenter; color: gh.youL ? root.accent : "black" }
            Repeater {
                model: 5
                Text {
                    text: gh.spell[index]; font.family: root.serif; font.pixelSize: root.fs(70); font.weight: Font.DemiBold
                    color: index < gh.youL ? root.accent : "#ccc"
                }
            }
        }
        Row {
            spacing: 30
            Caps { width: 200; text: root.t("TABLET"); anchors.verticalCenter: parent.verticalCenter }
            Repeater {
                model: 5
                Text {
                    text: gh.spell[index]; font.family: root.serif; font.pixelSize: root.fs(70); font.weight: Font.DemiBold
                    color: index < gh.tabL ? "black" : "#ccc"
                }
            }
        }
    }

    Row {
        id: fragRow
        y: 360; x: (858 - width) / 2; spacing: 4
        Repeater {
            model: gh.frag.split("")
            Text { text: modelData.toUpperCase(); font.family: root.serif; font.pixelSize: root.fs(130); font.weight: Font.DemiBold }
        }
        Text { visible: gh.frag === ""; text: "· · ·"; font.family: root.serif; font.pixelSize: root.fs(130); color: "#bbb" }
    }

    Caps {
        y: 540; width: 858; horizontalAlignment: Text.AlignHCenter
        color: gh.roundOver ? root.accent : "#555"
        text: gh.over ? root.t("MATCH OVER") : gh.roundOver ? root.t("ROUND OVER") : root.t("YOUR MOVE")
    }

    Serif {
        id: info
        y: 580; width: 820; x: 19; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(34); color: gh.roundOver ? root.accent : "#333"; text: gh.msg
    }

    Row {
        id: actions
        y: 760; x: (858 - width) / 2; spacing: 19
        Btn { width: 400; label: root.t("Hint"); size: 30; visible: gh.hintsOn; dim: gh.roundOver || gh.over; onClicked: gh.hint() }
        Btn { width: 438; label: gh.over ? root.t("New match") : root.t("Next round"); size: 30; filled: gh.roundOver || gh.over
              dim: !gh.roundOver && !gh.over; onClicked: gh.nextRound() }
    }

    Column {
        y: 920; x: 60; width: 738; spacing: 12
        Repeater {
            model: gh.history
            Serif { width: 738; font.pixelSize: root.fs(28); color: "#555"; wrapMode: Text.WordWrap; text: modelData }
        }
    }

    Grid {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 24; anchors.horizontalCenter: parent.horizontalCenter
        columns: 7; spacing: 10
        Repeater {
            model: "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")
            Btn {
                width: 114; height: 84; size: 34; label: modelData
                readonly property bool hl: gh.hintLetter === modelData.toLowerCase()
                dim: gh.loading || gh.roundOver || gh.over || gh.turn !== "you"
                border.width: hl ? 8 : 3; border.color: hl ? root.accent : dim ? "#bbb" : "black"
                onClicked: gh.play(modelData.toLowerCase())
            }
        }
    }
}

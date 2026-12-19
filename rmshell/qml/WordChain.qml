import QtQuick
import "WordChain.js" as WC
import "FiveLettersLib.js" as FL
import "Jumble.js" as JB
Item {
    id: wc
    property var idx: null                // word index, built from the word list on first use
    property var used: ({})               // words played this game
    property var chain: []               // [{who: "you" | "tablet", w: word}]
    property string required: ""          // letter the next word must start with ("" = any)
    property string level: "easy"         // "easy" or "hard" tablet
    property int best: 0                  // longest chain (words) so far
    property int wins: 0
    property int losses: 0
    property bool over: false
    property int hints: 0                 // hints used this game (not saved)
    property string hintWord: ""          // suggested word while its mark shows
    property string hintKey: ""
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property string msg: root.t("Type any word to open the chain")
    readonly property int count: chain.length
    readonly property var recent: chain.slice(Math.max(0, chain.length - 7))

    function save() { sys.writeData("wordchain", JSON.stringify({ best: best, wins: wins, losses: losses, level: level })) }
    function ensureIdx() {
        if (!idx) idx = WC.build(sys.readData("words") || "")
        return Object.keys(idx.set).length > 0
    }
    function newGame() {
        if (!ensureIdx()) { msg = root.t("Word list unavailable"); return }
        used = ({}); chain = []; required = ""; over = false; hints = 0; hintKey = ""; clearHint()
        msg = root.t("Type any word to open the chain")
    }
    function endGame(text, youWon) {
        over = true; msg = text + (youWon && hints > 0 ? " " + (hints === 1 ? root.t("(1 hint used)") : root.t("(%1 hints used)", hints)) : "")
        clearHint()
        if (youWon) wins++; else losses++
        if (chain.length > best) best = chain.length
        save()
    }
    // The player's word. Returns true when accepted.
    function play(raw) {
        if (over) { msg = root.t("Game over. Tap New game"); return false }
        var w = raw.trim().toLowerCase()
        if (!w.length) return false
        clearHint()
        var why = WC.check(idx, w, required, used)
        if (why) { msg = root.t(why); return false }
        var u = used; u[w] = true; used = u
        chain = chain.concat([{ who: "you", w: w }])
        required = w[w.length - 1]
        var r = WC.reply(idx, required, used, level, Math.random)
        if (!r) { endGame(root.t("Tablet has no word starting with %1. You win!", required.toUpperCase()), true); return true }
        var u2 = used; u2[r] = true; used = u2
        chain = chain.concat([{ who: "tablet", w: r }])
        required = r[r.length - 1]
        msg = root.t("Tablet played %1. Your word starts with %2", r.toUpperCase(), required.toUpperCase())
        save()
        return true
    }
    function clearHint() { hintWord = ""; hintT.stop() }
    function hint() {
        if (over) { msg = root.t("Game over. Tap New game"); return }
        if (!ensureIdx()) return
        var w = WC.suggest(idx, required, used, FL.answers.concat(JB.BANK))
        if (!w) { msg = root.t("No hint: no word starts with %1", required.toUpperCase()); return }
        var key = chain.length + ":" + w
        if (hintKey !== key) { hintKey = key; hints++ }
        hintWord = w; hintT.restart()
        msg = root.t("Try %1. It ends in %2, a hard letter for the tablet to follow", w.toUpperCase(), w[w.length - 1].toUpperCase())
    }
    Timer { id: hintT; interval: 8000; onTriggered: wc.hintWord = "" }
    function giveUp() { if (!over) endGame(root.t("You gave up. Tablet wins"), false) }
    function setLevel(l) { level = l; save(); msg = l === "hard" ? root.t("Hard tablet. Start a new game to use it") : root.t("Easy tablet. Start a new game to use it") }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("wordchain") || "null"); if (o) { best = o.best || 0; wins = o.wins || 0; losses = o.losses || 0; level = o.level || "easy" } } catch (e) {}
        newGame()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(hint)
    }

    AppHeader { id: hd; title: root.t("Word Chain"); note: root.t("BEST %1 · %2 W · %3 L", wc.best, wc.wins, wc.losses) }

    Row {
        id: ctlRow
        y: hd.y + hd.height + 16; x: 19; spacing: 10
        Btn { width: wc.hintsOn ? 200 : 260; label: wc.level === "hard" ? root.t("Tablet: Hard") : root.t("Tablet: Easy"); size: wc.hintsOn ? 24 : 28; onClicked: wc.setLevel(wc.level === "hard" ? "easy" : "hard") }
        Btn { width: wc.hintsOn ? 200 : 260; label: root.t("New game"); size: wc.hintsOn ? 24 : 28; filled: wc.over; onClicked: wc.newGame() }
        Btn { width: wc.hintsOn ? 200 : 260; label: root.t("Give up"); size: wc.hintsOn ? 24 : 28; dim: wc.over || wc.count === 0; onClicked: wc.giveUp() }
        Btn { width: 200; label: root.t("Hint"); size: 24; visible: wc.hintsOn; dim: wc.over; onClicked: wc.hint() }
    }

    Caps {
        y: ctlRow.y + 120; width: 858; horizontalAlignment: Text.AlignHCenter; color: "#777"
        text: wc.over ? root.t("GAME OVER · %1 WORDS", wc.count) : root.t("%1 WORDS IN THE CHAIN", wc.count)
    }

    Column {
        id: whose
        y: ctlRow.y + 170; x: 0; width: 858; spacing: 0
        Text {
            width: 858; horizontalAlignment: Text.AlignHCenter
            visible: !wc.over
            font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold; font.letterSpacing: 3; color: "#777"
            text: wc.count === 0 ? root.t("YOUR WORD CAN START WITH ANY LETTER") : root.t("NEXT WORD STARTS WITH")
        }
        Text {
            width: 858; horizontalAlignment: Text.AlignHCenter
            visible: !wc.over
            font.family: root.serif; font.pixelSize: root.fs(150); font.weight: Font.DemiBold
            color: wc.count === 0 ? "#999" : root.accent
            text: wc.count === 0 ? "?" : wc.required.toUpperCase()
        }
    }

    // recent words, newest at the bottom
    Column {
        y: ctlRow.y + 394; x: 60; width: 738; spacing: 10
        Repeater {
            model: wc.recent
            Row {
                spacing: 24
                Text {
                    width: 150; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold; font.letterSpacing: 2
                    color: modelData.who === "you" ? "black" : "#777"; text: modelData.who === "you" ? root.t("YOU") : root.t("TABLET")
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    font.family: root.serif; font.pixelSize: root.fs(46); font.weight: Font.DemiBold
                    color: modelData.who === "you" ? "black" : "#777"; text: modelData.w
                }
            }
        }
    }

    Rectangle { visible: wc.hintWord !== ""; x: 59; y: typing.y - 4; width: 740; height: typing.height + 8; radius: 10
                color: "transparent"; border.width: 5; border.color: root.accent }
    Text {
        id: typing
        y: 934; width: 858; horizontalAlignment: Text.AlignHCenter
        font.family: root.serif; font.pixelSize: root.fs(56); font.weight: Font.DemiBold
        color: kb.text.length ? "black" : wc.hintWord !== "" ? root.accent : "#777"
        text: kb.text.length ? kb.text.toUpperCase() : wc.hintWord !== "" ? wc.hintWord.toUpperCase() : root.t("type a word")
    }

    Serif {
        id: info
        y: 1010; width: 820; x: 19; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(30); color: wc.over ? root.accent : "#555"; text: wc.msg
    }

    Keyboard {
        id: kb
        anchors.bottom: parent.bottom
        onEnter: { if (wc.play(text)) text = "" }
        onHide: {}
    }
}

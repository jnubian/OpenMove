import QtQuick
import "HintsGames.js" as HG
Item {
    id: me
    property var cards: []
    property var shown: []
    property var found: []
    property var pick: []
    property int moves: 0
    property var seen: []                // cards turned up at least once
    property int hints: 0
    property var hintCards: []           // cards to turn, empty = no hint shown
    property string hintText: ""
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    function deal() {
        var l = "ABCDEFGHJK".split(""), d = l.concat(l)
        for (var i = d.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = d[i]; d[i] = d[j]; d[j] = t }
        cards = d; var z = d.map(function() { return false }); shown = z.slice(); found = z.slice(); pick = []; moves = 0
        seen = z.slice(); hints = 0; clearHint()
    }
    function clearHint() { hintCards = []; hintText = "" }
    function giveHint() {
        if (won || hide.running) return
        var h = HG.memoryHint(cards, seen, found, pick)
        if (!h) { hintCards = []; hintText = root.t("No hint: turn a card first"); return }
        hintCards = h.b >= 0 ? [h.a, h.b] : [h.a]; hints++; hintTimer.restart()
        hintText = h.kind === "pair" ? root.t("You have seen both ringed cards: they match") : h.kind === "mate" ? root.t("The ringed card matches the one turned up") : root.t("No known match: turn the ringed card to learn more")
    }
    function flip(i) {
        if (found[i] || shown[i] || hide.running) return
        var s = shown.slice(); s[i] = true; shown = s
        var sn = seen.slice(); sn[i] = true; seen = sn
        clearHint()
        var p = pick.concat([i]); pick = p
        if (p.length === 2) {
            moves++
            if (cards[p[0]] === cards[p[1]]) { var f = found.slice(); f[p[0]] = f[p[1]] = true; found = f; pick = [] }
            else hide.start()
        }
    }
    Timer { id: hide; interval: 1100; onTriggered: { var s = me.shown.slice(); s[me.pick[0]] = s[me.pick[1]] = false; me.shown = s; me.pick = [] } }
    Timer { id: hintTimer; interval: 8000; onTriggered: me.clearHint() }
    Component.onCompleted: { deal(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(giveHint) }
    readonly property bool won: found.length > 0 && found.every(function(f) { return f })
    AppHeader { id: hd; title: root.t("Memory"); note: me.won ? root.t("DONE IN %1 MOVES", me.moves) + (me.hints > 0 ? " · " + (me.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", me.hints)) : "") : root.t("%1 MOVES", me.moves) }
    Grid {
        anchors.top: hd.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; columns: 4; spacing: 18
        Repeater {
            model: me.cards
            Rectangle {
                width: 198; height: 248; radius: 16; border.width: me.hintCards.indexOf(index) >= 0 ? 8 : 4; border.color: me.hintCards.indexOf(index) >= 0 ? root.accent : "black"
                readonly property bool up: me.shown[index] || me.found[index]
                color: up ? (me.found[index] ? "#d3e9d8" : "white") : "#1f4f99"
                Text { anchors.centerIn: parent; visible: parent.up; text: modelData; font.family: root.serif; font.pixelSize: root.fs(150); font.weight: Font.DemiBold
                       color: me.found[index] ? root.green : "black" }
                MouseArea { anchors.fill: parent; onClicked: me.flip(index) }
            }
        }
    }
    Serif { visible: me.hintText !== ""; anchors.bottom: bot.top; anchors.bottomMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(28); font.weight: Font.DemiBold
            elide: Text.ElideRight; text: me.hintText }
    Row { id: bot; anchors.bottom: parent.bottom; spacing: 24
        Btn { visible: me.hintsOn; width: 417; label: root.t("Hint"); dim: me.won; onClicked: me.giveHint() }
        Btn { width: me.hintsOn ? 417 : 858; label: me.won ? root.t("Play again") : root.t("New game"); filled: me.won; onClicked: me.deal() } }
}

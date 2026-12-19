import QtQuick
import "HintsGames.js" as HG
Item {
    id: cb
    readonly property var colors: ["#d4141c", "#1f5fbf", "#178a3c", "#e09a00", "#222222", "#8e44ad"]
    readonly property var letters: ["R", "B", "G", "Y", "K", "P"]
    property var secret: []
    property var guesses: []                  // [{g: [..], black, white}]
    property var cur: []
    property bool dupes: true
    property int hints: 0
    property bool hintShown: false       // the current row holds a suggested code
    property string hintText: ""
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property bool won: guesses.length > 0 && guesses[guesses.length - 1].black === 4
    readonly property bool lost: !won && guesses.length >= 10
    function reset() { var s = [], pool = [0, 1, 2, 3, 4, 5]
        for (var i = 0; i < 4; i++) { if (dupes) s.push(Math.floor(Math.random() * 6)); else s.push(pool.splice(Math.floor(Math.random() * pool.length), 1)[0]) }
        secret = s; guesses = []; cur = []; hints = 0; clearHint() }
    function clearHint() { hintShown = false; hintText = "" }
    function giveHint() {
        if (won || lost) return
        var c = HG.codeHint(guesses, dupes)
        if (!c) { hintText = root.t("No hint: no code fits all the clues. Check the rows above."); return }
        cur = c; hintShown = true; hints++; hintTimer.restart()
        hintText = guesses.length ? root.t("The ringed row fits every clue so far. Press Check") : root.t("A good opening guess is in the ringed row. Press Check")
    }
    function score(g) { var bl = 0, wh = 0, sc = [0, 0, 0, 0, 0, 0], gc = [0, 0, 0, 0, 0, 0]
        for (var i = 0; i < 4; i++) { if (g[i] === secret[i]) bl++; else { sc[secret[i]]++; gc[g[i]]++ } }
        for (var k = 0; k < 6; k++) wh += Math.min(sc[k], gc[k]); return [bl, wh] }
    function submit() { if (cur.length !== 4) return; clearHint(); var s = score(cur); guesses = guesses.concat([{ g: cur.slice(), black: s[0], white: s[1] }]); cur = [] }
    Timer { id: hintTimer; interval: 8000; onTriggered: cb.hintShown = false }
    Component.onCompleted: { reset(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(giveHint) }
    AppHeader { id: hd; title: root.t("Code Breaker"); note: cb.won && cb.hints > 0 ? (cb.hints === 1 ? root.t("CRACKED · 1 HINT") : root.t("CRACKED · %1 HINTS", cb.hints)) : root.t("%1 TRIES LEFT", 10 - cb.guesses.length) }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 2; width: 858; font.pixelSize: root.fs(27); color: cb.hintText !== "" ? "black" : "#777"; wrapMode: Text.WordWrap
            text: cb.hintText !== "" ? cb.hintText : root.t("Crack the 4-colour code · ● right colour, right place · ○ right colour, wrong place") }
    Column {
        id: rows; anchors.top: sub.bottom; anchors.topMargin: 14; spacing: 8
        Repeater { model: 10
            Rectangle { width: 858; height: 96; radius: 12; color: index === cb.guesses.length && !cb.won && !cb.lost ? "#f4f4f4" : "white"; border.width: cb.hintShown && index === cb.guesses.length ? 6 : 1; border.color: cb.hintShown && index === cb.guesses.length ? "black" : "#ddd"
                readonly property int rowIdx: index
                readonly property var row: index < cb.guesses.length ? cb.guesses[index] : null
                readonly property var pegs: row ? row.g : (index === cb.guesses.length ? cb.cur : [])
                Caps { x: 16; anchors.verticalCenter: parent.verticalCenter; text: index + 1; color: "#666" }
                Row { x: 70; anchors.verticalCenter: parent.verticalCenter; spacing: 18
                    Repeater { model: 4
                        Rectangle { width: 76; height: 76; radius: 38; readonly property int c: parent.parent.pegs[index] === undefined ? -1 : parent.parent.pegs[index]
                                    color: c < 0 ? "#eee" : cb.colors[c]; border.width: 2; border.color: "#bbb"
                            Text { anchors.centerIn: parent; visible: parent.c >= 0; text: parent.c >= 0 ? cb.letters[parent.c] : ""; color: "white"; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(30) }
                            MouseArea { anchors.fill: parent; onClicked: if (parent.parent.parent.rowIdx === cb.guesses.length && index < cb.cur.length) { var c = cb.cur.slice(); c.splice(index, 1); cb.clearHint(); cb.cur = c } } } } }
                Grid { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; columns: 2; spacing: 8; visible: parent.row !== null
                    Repeater { model: 4
                        Rectangle { width: 28; height: 28; radius: 14; readonly property var r: parent.parent.row
                                    color: r && index < r.black ? "black" : "transparent"; border.width: r && index < r.black + r.white ? 3 : 1; border.color: r && index < r.black + r.white ? "black" : "#ddd" } } }
            } }
    }
    Row { id: secretRow; anchors.top: rows.bottom; anchors.topMargin: 14; spacing: 18; visible: cb.won || cb.lost
        Caps { anchors.verticalCenter: parent.verticalCenter; text: cb.won ? root.t("CRACKED IN %1", cb.guesses.length) : root.t("THE CODE WAS"); color: cb.won ? root.green : root.accent; width: 280 }
        Repeater { model: cb.secret; Rectangle { width: 60; height: 60; radius: 30; color: cb.colors[modelData]
            Text { anchors.centerIn: parent; text: cb.letters[modelData]; color: "white"; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(26) } } } }
    Row { anchors.bottom: ctl.top; anchors.bottomMargin: 14; spacing: 12; visible: !cb.won && !cb.lost
        Repeater { model: 6
            Rectangle { width: 132; height: 100; radius: 16; color: cb.colors[index]
                Text { anchors.centerIn: parent; text: cb.letters[index]; color: "white"; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(40) }
                MouseArea { anchors.fill: parent; onClicked: if (cb.cur.length < 4) { cb.clearHint(); cb.cur = cb.cur.concat([index]) } } } } }
    Row { id: ctl; anchors.bottom: parent.bottom; spacing: cb.hintsOn ? 14 : 18
        Btn { width: cb.hintsOn ? 204 : 274; size: 28; label: cb.dupes ? root.t("Dupes: on") : root.t("Dupes: off"); onClicked: { cb.dupes = !cb.dupes; cb.reset() } }
        Btn { visible: cb.hintsOn; width: 204; label: root.t("Hint"); dim: cb.won || cb.lost; onClicked: cb.giveHint() }
        Btn { width: cb.hintsOn ? 204 : 274; label: (cb.won || cb.lost) ? root.t("New code") : root.t("Check"); filled: cb.cur.length === 4 || cb.won || cb.lost; dim: !(cb.won || cb.lost) && cb.cur.length !== 4
              onClicked: { if (cb.won || cb.lost) cb.reset(); else cb.submit() } }
        Btn { width: cb.hintsOn ? 204 : 274; label: root.t("Clear"); onClicked: { cb.clearHint(); cb.cur = [] } } }
}

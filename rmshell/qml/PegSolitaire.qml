import QtQuick
import "PegSolitaire.js" as P
Item {
    id: pg
    property var b: []                        // 49 cells: -1 off board, 0 hole, 1 peg
    property int sel: -1
    property var hist: []
    property int hints: 0
    property var hintJump: null          // { from, to } of the hinted jump, null = no hint shown
    property string hintText: ""
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property int pegs: b.filter(function(x) { return x === 1 }).length
    function clearHint() { hintJump = null; hintText = "" }
    function giveHint() {
        if (pegs <= 1) return
        var h = P.hint(b)
        if (!h) { hintJump = null; hintText = root.t("No hint: no jump is left. Undo or start again."); return }
        if (h.hopeless) { hintJump = null; hintText = root.t("No hint: one peg can no longer be reached. Undo or start again."); return }
        hintJump = { from: h.from, to: h.to }; hints++; hintTimer.restart()
        hintText = h.win ? root.t("Jump the ringed peg into the ringed hole: a win is still possible") : root.t("Try the ringed jump. I could not check that it wins")
    }
    function reset() { clearHint(); hints = 0; b = P.start(); sel = -1; hist = [] }
    function jumps(i) { return P.jumps(b, i) }
    // won | stuck (no jump left) | hopeless (jumps left but one peg can't be reached any more) | play
    readonly property string phase: b.length ? P.status(b) : "play"
    readonly property bool stuck: phase === "stuck" || phase === "hopeless"
    function tap(i) {
        clearHint()
        if (b[i] === 1) { sel = jumps(i).length ? i : -1; return }
        if (sel < 0 || b[i] !== 0) return
        var j = jumps(sel).filter(function(x) { return x[0] === i }); if (!j.length) return
        hist = hist.concat([b.slice()]); var a = b.slice(); a[sel] = 0; a[j[0][1]] = 0; a[i] = 1; b = a; sel = jumps(i).length ? i : -1
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: pg.clearHint() }
    Component.onCompleted: { reset(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(giveHint) }
    AppHeader { id: hd; title: root.t("Peg Solitaire"); note: pg.stuck ? (pg.phase === "stuck" ? root.t("NO MOVES LEFT") : root.t("NO WAY TO WIN")) + root.t(" · %1 PEGS", pg.pegs) : pg.pegs === 1 && pg.hints > 0 ? (pg.hints === 1 ? root.t("ONE PEG · 1 HINT") : root.t("ONE PEG · %1 HINTS", pg.hints)) : root.t("%1 PEGS LEFT", pg.pegs) }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 6; width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(30); color: "#777"
            text: root.t("Jump a peg over a neighbour into an empty hole · finish with one peg in the centre") }
    Grid { id: board; anchors.top: sub.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; columns: 7
        Repeater { model: 49
            Item { width: 118; height: 118
                readonly property int v: pg.b[index] === undefined ? -1 : pg.b[index]
                readonly property bool target: pg.sel >= 0 && pg.jumps(pg.sel).some(function(x) { return x[0] === index })
                Rectangle { visible: parent.v >= 0; anchors.centerIn: parent; width: 104; height: 104; radius: 52; color: parent.target ? "#fff3d6" : "#eee"; border.width: parent.target ? 5 : 0; border.color: root.amber }
                Rectangle { visible: parent.v === 1; anchors.centerIn: parent; width: 80; height: 80; radius: 40
                            color: pg.sel === index ? root.accent : index === 24 && pg.pegs === 1 ? root.green : "#1f4f99" }
                Rectangle { visible: pg.hintJump !== null && (pg.hintJump.from === index || pg.hintJump.to === index); anchors.centerIn: parent; width: 112; height: 112; radius: 56
                            color: "transparent"; border.width: 6; border.color: "black" }
                MouseArea { anchors.fill: parent; onClicked: pg.tap(index) } } } }
    Serif { anchors.top: board.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(pg.pegs === 1 ? 50 : 38); font.weight: Font.DemiBold
            color: pg.pegs === 1 ? root.green : pg.stuck ? root.accent : "black"
            text: pg.pegs === 1 ? (pg.b[24] === 1 ? root.t("Perfect — centre peg!") : root.t("One peg left!")) : pg.phase === "stuck" ? root.t("No moves left. Undo or start again.") : pg.phase === "hopeless" ? root.t("One peg is out of reach. Undo or start again.") : pg.hintText }
    Row { anchors.bottom: parent.bottom; spacing: pg.hintsOn ? 12 : 18
        Btn { width: pg.hintsOn ? 274 : 420; label: root.t("Undo"); dim: !pg.hist.length; onClicked: if (pg.hist.length) { pg.clearHint(); pg.b = pg.hist[pg.hist.length - 1]; pg.hist = pg.hist.slice(0, -1); pg.sel = -1 } }
        Btn { visible: pg.hintsOn; width: 274; label: root.t("Hint"); dim: pg.pegs <= 1; onClicked: pg.giveHint() }
        NewBtn { width: pg.hintsOn ? 274 : 420; caption: root.t("Restart"); filledWhen: pg.stuck || pg.pegs === 1; busy: pg.hist.length > 0 && !pg.stuck && pg.pegs > 1; onConfirmed: pg.reset() } }
}

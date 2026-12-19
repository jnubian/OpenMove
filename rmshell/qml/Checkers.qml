import QtQuick
import "Checkers.js" as C
Item {
    id: ck
    property var b: C.start()
    property string turn: "w"           // whose move: "w" = you (white), "b" = tablet
    property int sel: -1                // selected square of yours
    property var trail: []              // squares already visited by the selected piece's jump sequence
    property var last: null             // last move played (for highlight)
    property int level: 1               // 0 easy, 1 medium, 2 hard
    property var rec: [0, 0, 0]         // wins, losses, draws
    property int quiet: 0               // plies since the last capture
    property bool thinking: false
    property string result: ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property var hintMv: null
    property string hintText: ""
    // t: "Takes one piece"  // t: "Takes %1 pieces"  // t: "Becomes a king"  // t: "The best move after looking ahead"   (Checkers.js hint)
    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    Timer { id: hintT; interval: 8000; onTriggered: ck.clearHint() }
    function showHint() {
        if (thinking || result !== "" || turn !== "w") return
        var r = C.hint(b); if (!r) return
        if (!hintMv) hints++
        hintMv = r.m; hintText = root.t("Hint: move the dark-ringed piece to the red-ringed square. %1", root.t(r.why)); hintT.restart()
    }
    onBChanged: clearHint()
    onSelChanged: clearHint()
    readonly property var legal: result === "" && turn === "w" ? C.legal(b, "w") : []
    readonly property var cands: sel < 0 ? [] : legal.filter(function(m) {
        if (m.from !== sel || m.path.length <= trail.length) return false
        for (var j = 0; j < trail.length; j++) if (m.path[j] !== trail[j]) return false
        return true })
    readonly property var targets: cands.map(function(m) { return m.path[trail.length] })
    readonly property bool mustCapture: legal.length > 0 && legal[0].caps.length > 0

    function save() {
        sys.writeData("checkers", JSON.stringify({ b: b, turn: turn, level: level, rec: rec, quiet: quiet, last: last, result: result }))
    }
    // t: "Draw: 40 moves without a capture"  // t: "You win!"  // t: "Tablet wins"   (shown via root.t(ck.result))
    function finish(text, idx) {
        result = text
        var r = rec.slice(); r[idx]++; rec = r
        thinking = false; sel = -1; trail = []
        save()
    }
    function afterMove(side) {
        var nxt = C.legal(b, side === "w" ? "b" : "w")
        if (quiet >= 80) return finish("Draw: 40 moves without a capture", 2)
        if (!nxt.length) return side === "w" ? finish("You win!", 0) : finish("Tablet wins", 1)
        turn = side === "w" ? "b" : "w"
        if (turn === "b") { thinking = true; ai.start() }
        save()
    }
    function play(m, side) {
        var wasMan = !C.isKing(b[m.from])
        var nb = C.apply(b, m)
        var end = m.path[m.path.length - 1]
        var promoted = wasMan && C.isKing(nb[end])
        b = nb; last = m; sel = -1; trail = []
        quiet = m.caps.length || promoted ? 0 : quiet + 1
        afterMove(side)
    }
    function tap(i) {
        if (thinking || result !== "" || turn !== "w") return
        if (sel >= 0) {
            var hit = cands.filter(function(m) { return m.path[trail.length] === i })
            if (hit.length) {
                var done = hit.filter(function(m) { return m.path.length === trail.length + 1 })
                if (done.length) play(done[0], "w")
                else trail = trail.concat([i])
                return
            }
        }
        if (C.owner(b[i]) === "w" && legal.some(function(m) { return m.from === i })) { sel = i; trail = [i] }
        else { sel = -1; trail = [] }
    }
    function aiMove() {
        var m = C.choose(b, "b", [2, 4, 6][level], level === 0 ? 90 : 0)
        thinking = false
        if (!m) return finish("You win!", 0)
        var wasMan = !C.isKing(b[m.from])
        var nb = C.apply(b, m)
        var promoted = wasMan && C.isKing(nb[m.path[m.path.length - 1]])
        b = nb; last = m
        quiet = m.caps.length || promoted ? 0 : quiet + 1
        afterMove("b")
    }
    function reset() {
        b = C.start(); turn = "w"; sel = -1; trail = []; last = null; quiet = 0; result = ""; thinking = false; hints = 0; clearHint()
        save()
    }
    Timer { id: ai; interval: 400; onTriggered: ck.aiMove() }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try {
            var o = JSON.parse(sys.readData("checkers") || "null")
            if (o && o.b && o.b.length === 64) {
                b = o.b; turn = o.turn; level = o.level; rec = o.rec || [0, 0, 0]; quiet = o.quiet || 0; last = o.last; result = o.result || ""
                if (result === "" && turn === "b") { thinking = true; ai.start() }
            }
        } catch (e) {}
    }
    Component.onDestruction: ai.stop()

    AppHeader { id: hd; title: root.t("Checkers"); note: root.t("W %1 · L %2 · D %3", ck.rec[0], ck.rec[1], ck.rec[2]) + (ck.hints > 0 && ck.result === "You win!" ? " · " + (ck.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", ck.hints)) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.fs(28); color: "#777"; text: root.t("You are white · captures are mandatory") }
    Item {
        id: board
        y: hd.y + hd.height + 70; width: 858; height: 858
        Repeater {
            model: 64
            Rectangle {
                id: cell
                readonly property int r: Math.floor(index / 8)
                readonly property int c: index % 8
                readonly property bool dark: (r + c) % 2 === 1
                readonly property string p: ck.b[index] || ""
                readonly property bool onLast: ck.last !== null && ck.last.path.indexOf(index) >= 0
                readonly property bool isTarget: ck.targets.indexOf(index) >= 0
                x: c * 107.25; y: r * 107.25; width: 107.25; height: 107.25
                color: !dark ? "white" : onLast ? "#e9dca8" : "#a3a3a3"
                border.width: ck.sel === index ? 7 : 0; border.color: root.accent
                Rectangle {
                    visible: cell.p !== ""
                    anchors.centerIn: parent; width: 80; height: 80; radius: 40
                    color: cell.p.toLowerCase() === "w" ? "white" : "#1c1c1c"
                    border.width: 4; border.color: "black"
                    Text { anchors.centerIn: parent; visible: C.isKing(cell.p); text: "♛"; font.family: "Noto Sans"; font.pixelSize: 46
                           color: cell.p === "W" ? root.amber : "#f2c200" }
                }
                Rectangle { visible: cell.isTarget; anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: root.green }
                Rectangle { visible: ck.hintMv !== null && ck.hintMv.path.indexOf(index) >= 0; anchors.fill: parent; anchors.margins: 3; color: "transparent"; border.width: 7
                            border.color: ck.hintMv !== null && ck.hintMv.path[0] === index ? "black" : root.accent }
                MouseArea { anchors.fill: parent; onClicked: ck.tap(index) }
            }
        }
    }
    Serif { id: st; anchors.top: board.bottom; anchors.topMargin: 16; width: 858; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.fs(46); font.weight: Font.DemiBold
            color: ck.result === "You win!" ? root.green : ck.result !== "" ? root.accent : ck.mustCapture ? root.accent : "black"
            text: ck.result !== "" ? root.t(ck.result) : ck.thinking ? root.t("Tablet is thinking…") : ck.mustCapture ? root.t("You must capture") : root.t("Your move") }
    Serif { anchors.top: st.bottom; anchors.topMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(ck.hintText ? 32 : 26); color: ck.hintText ? "black" : "#777"
            text: ck.hintText ? ck.hintText : ck.sel >= 0 ? root.t("Tap a green dot to move there. Multi-jumps: tap each landing square in turn.") : root.t("Tap a piece of yours to select it.") }
    Row {
        anchors.bottom: parent.bottom; width: 858; spacing: ck.hintOn ? 9 : 12
        Btn { width: ck.hintOn ? 280 : 423; label: root.t("New game"); filled: ck.result !== ""; onClicked: ck.reset() }
        Btn { width: 280; visible: ck.hintOn; label: root.t("Hint"); dim: ck.thinking || ck.result !== "" || ck.turn !== "w"; onClicked: ck.showHint() }
        Btn { width: ck.hintOn ? 280 : 423; size: ck.hintOn ? 28 : 32; label: root.t("Level: %1", [root.t("Easy"), root.t("Medium"), root.t("Hard")][ck.level])
              onClicked: { ck.level = (ck.level + 1) % 3; ck.save() } }
    }
}

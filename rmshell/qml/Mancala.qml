import QtQuick
import "MancalaAI.js" as K
Item {
    id: mc
    property var b: K.newBoard()
    property int turn: 0              // 0 = you, 1 = tablet
    property bool over: false
    property int last: -1
    property int level: 1             // 0 easy, 1 normal, 2 hard
    property string msg: root.t("Your move — tap one of your pits")
    property var rec: [0, 0, 0]       // wins, losses, draws
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property int hintPit: -1
    property string hintText: ""
    function clearHint() { hintPit = -1; hintText = ""; hintT.stop() }
    function showHint() {
        if (over || turn !== 0) return
        var r = K.hint(b); if (!r) return
        if (hintPit < 0) hints++
        hintPit = r.pit; hintText = root.t("Hint: sow pit %1. %2", r.pit + 1, root.t(r.why)); hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: mc.clearHint() }
    onBChanged: clearHint()
    readonly property var depths: [2, 5, 7]
    readonly property var names: [root.t("Easy"), root.t("Normal"), root.t("Hard")]
    function save() { sys.writeData("mancala", JSON.stringify({ rec: rec, level: level })) }
    function reset() { b = K.newBoard(); turn = 0; over = false; last = -1; msg = root.t("Your move — tap one of your pits"); hints = 0; clearHint() }
    function play(pit) {
        var who = turn, r = K.sow(b, who, pit)
        b = r.b; last = r.last
        var t = who === 0 ? root.t("You sowed pit %1", pit + 1) : root.t("Tablet sowed pit %1", pit - 6)
        if (r.cap) t += " · " + root.t("captured %1", r.cap)
        if (r.extra) t += " · " + root.t("goes again")
        if (r.over) {
            over = true
            var m = b[6], o = b[13], z = rec.slice()
            if (m > o) z[0]++; else if (o > m) z[1]++; else z[2]++
            rec = z; save()
            t = m > o ? root.t("You win %1 – %2", m, o) : o > m ? root.t("Tablet wins %1 – %2", o, m) : root.t("Draw %1 – %2", m, o)
        } else turn = r.turn
        msg = t
        if (!over && turn === 1) ai.start()
    }
    function tap(i) { if (over || turn !== 0 || i > 5 || !b[i]) return; play(i) }
    Timer { id: ai; interval: 700; onTriggered: { if (mc.over || mc.turn !== 1) return
        play(K.bestMove(mc.b, 1, mc.depths[mc.level])) } }
    Component.onCompleted: { if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try { var d = JSON.parse(sys.readData("mancala") || "{}"); if (d.rec) rec = d.rec; if (d.level !== undefined) level = d.level } catch (e) {} }

    AppHeader { id: hd; title: root.t("Mancala"); note: root.t("W %1 · L %2 · D %3", mc.rec[0], mc.rec[1], mc.rec[2]) + (mc.hints > 0 && mc.over && mc.b[6] > mc.b[13] ? " · " + (mc.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", mc.hints)) : "") }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); font.weight: Font.DemiBold
            color: mc.over ? (mc.b[6] > mc.b[13] ? root.green : mc.b[6] < mc.b[13] ? root.accent : "black") : "black"; text: mc.hintText && !mc.over ? mc.hintText : mc.msg }
    Caps { id: c1; anchors.top: st.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; text: root.t("TABLET") }
    Item {
        id: board; anchors.top: c1.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; width: 858; height: 520
        Rectangle { anchors.fill: parent; radius: 40; color: "#fbf3e2"; border.width: 3; border.color: "black" }
        // stores
        Repeater { model: 2
            Rectangle { readonly property int si: index    // 0 = yours (right), 1 = tablet (left)
                x: si === 0 ? 858 - 24 - 112 : 24; y: 24; width: 112; height: 472; radius: 56
                color: si === 0 ? "#cfe0f7" : "#f7d0d2"; border.width: 4; border.color: "black"
                Text { anchors.centerIn: parent; text: mc.b[si === 0 ? 6 : 13]; font.family: root.serif; font.pixelSize: root.fs(72); font.weight: Font.DemiBold; color: "black" }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 330; text: si === 0 ? root.t("YOU") : root.t("TABLET"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: "#555" } } }
        // pits: two rows
        Repeater { model: 12
            Rectangle {
                readonly property bool mine: index < 6
                readonly property int pit: mine ? index : 12 - (index - 6)     // top row, left-to-right = 12..7
                readonly property int cnt: mc.b[pit] || 0
                readonly property bool ok: mine && mc.turn === 0 && !mc.over && cnt > 0
                x: 162 + (mine ? index : index - 6) * 90; y: mine ? 280 : 40; width: 84; height: 200; radius: 42
                color: mc.last === pit ? "#fbe8bf" : "white"
                border.width: mc.hintPit === pit ? 12 : ok ? 6 : 3; border.color: mc.hintPit === pit ? root.accent : mine ? root.blue : "#999"
                Text { anchors.centerIn: parent; text: parent.cnt; font.family: root.serif; font.pixelSize: root.fs(64); font.weight: Font.DemiBold; color: parent.cnt ? "black" : "#bbb" }
                Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 14
                       text: parent.mine ? parent.pit + 1 : parent.pit - 6; font.family: root.sans; font.pixelSize: root.fs(20); color: "#888" }
                MouseArea { anchors.fill: parent; onClicked: mc.tap(parent.pit) } } }
    }
    Caps { id: c2; anchors.top: board.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; text: root.t("YOU — TAP A PIT") }
    Serif { anchors.top: c2.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(30); color: "#777"
            text: root.t("Seeds run anticlockwise · your store is on the right") }
    Row { anchors.bottom: parent.bottom; spacing: 24; anchors.horizontalCenter: parent.horizontalCenter
        Btn { width: mc.hintOn ? 270 : 417; label: mc.names[mc.level]; onClicked: { mc.level = (mc.level + 1) % 3; mc.save() } }
        Btn { width: 270; visible: mc.hintOn; label: root.t("Hint"); dim: mc.over || mc.turn !== 0; onClicked: mc.showHint() }
        Btn { width: mc.hintOn ? 270 : 417; label: root.t("New game"); filled: mc.over; onClicked: mc.reset() } }
}

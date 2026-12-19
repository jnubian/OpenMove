import QtQuick
import "UltimateAI.js" as U
Item {
    id: un
    property var s: U.newState()
    property int level: 1
    property var rec: [0, 0, 0]
    property string msg: root.t("Your move — you are X, play anywhere")
    property var wline: []
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property int hintMove: -1
    property string hintText: ""
    function clearHint() { hintMove = -1; hintText = ""; hintT.stop() }
    function showHint() {
        if (s.w || s.t !== 1 || ai.running) return
        var r = U.hint(s, 700); if (!r) return
        if (hintMove < 0) hints++
        hintMove = r.move; hintText = root.t("Hint: %1", root.t(r.why)); hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: un.clearHint() }
    onSChanged: clearHint()
    property var legalMoves: U.legal(s)
    readonly property var budget: [250, 1200, 3500]
    readonly property var names: [root.t("Easy"), root.t("Normal"), root.t("Hard")]
    function save() { sys.writeData("ultimatenoughts", JSON.stringify({ rec: rec, level: level })) }
    function reset() { s = U.newState(); legalMoves = U.legal(s); wline = []; msg = root.t("Your move — you are X, play anywhere"); hints = 0; clearHint() }
    function move(m) {
        var who = s.t, ns = U.copy(s); U.play(ns, m); s = ns; legalMoves = U.legal(s)
        var b = m % 9
        if (s.w) {
            var z = rec.slice(); z[s.w === 1 ? 0 : s.w === 2 ? 1 : 2]++; rec = z; save()
            wline = U.lineWin(s.bw, s.w) || []
            msg = s.w === 1 ? root.t("You win the big board!") : s.w === 2 ? root.t("Tablet wins the big board") : root.t("Draw")
        } else if (who === 1) msg = s.nx >= 0 ? root.t("Your move — play in the highlighted board") : root.t("Your move — that board is closed, play anywhere")
        else msg = s.nx >= 0 ? [root.t("Tablet sent you to the top left board"), root.t("Tablet sent you to the top middle board"), root.t("Tablet sent you to the top right board"), root.t("Tablet sent you to the middle left board"), root.t("Tablet sent you to the centre board"), root.t("Tablet sent you to the middle right board"), root.t("Tablet sent you to the bottom left board"), root.t("Tablet sent you to the bottom middle board"), root.t("Tablet sent you to the bottom right board")][s.nx] : root.t("Tablet thinks…")
        if (!s.w && s.t === 2) { if (s.nx < 0) msg = root.t("Tablet thinks…"); ai.start() }
    }
    function tap(m) { if (s.w || s.t !== 1 || legalMoves.indexOf(m) < 0) return; move(m) }
    Timer { id: ai; interval: 600; onTriggered: { if (un.s.w || un.s.t !== 2) return; un.move(U.bestMove(un.s, un.budget[un.level])) } }
    Component.onCompleted: { if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try { var d = JSON.parse(sys.readData("ultimatenoughts") || "{}"); if (d.rec) rec = d.rec; if (d.level !== undefined) level = d.level } catch (e) {} }

    AppHeader { id: hd; title: root.t("Ultimate"); note: root.t("W%1 L%2 D%3", un.rec[0], un.rec[1], un.rec[2]) + (un.hints > 0 && un.s.w === 1 ? " · " + (un.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", un.hints)) : "") }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 12; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
            color: un.s.w === 1 ? root.green : un.s.w === 2 ? root.accent : "black"; text: un.hintText && !un.s.w ? un.hintText : un.msg }
    Item {
        id: board; anchors.top: st.bottom; anchors.topMargin: 22; width: 858; height: 858
        Repeater { model: 9
            Rectangle {
                readonly property int bi: index
                readonly property int bw: un.s.bw[bi]
                readonly property bool active: !un.s.w && un.s.t === 1 && un.legalMoves.some(function (m) { return Math.floor(m / 9) === bi })
                x: (bi % 3) * 294; y: Math.floor(bi / 3) * 294; width: 270; height: 270; radius: 10
                color: bw === 1 ? "#cfe0f7" : bw === 2 ? "#f7d0d2" : bw === 3 ? "#eee" : active ? "#fbe8bf" : "white"
                border.width: active ? 5 : 3; border.color: active ? root.amber : "black"
                Repeater { model: 2
                    Rectangle { x: 90 * (index + 1) - 1; y: 12; width: 2; height: 246; color: "#999" } }
                Repeater { model: 2
                    Rectangle { y: 90 * (index + 1) - 1; x: 12; height: 2; width: 246; color: "#999" } }
                Repeater { model: 9
                    Item { x: (index % 3) * 90; y: Math.floor(index / 3) * 90; width: 90; height: 90
                        readonly property int m: bi * 9 + index
                        readonly property int v: un.s.c[m]
                        Text { anchors.centerIn: parent; text: parent.v === 1 ? "X" : parent.v === 2 ? "O" : ""
                               font.family: root.sans; font.pixelSize: root.fs(62); font.weight: Font.Bold; color: parent.v === 1 ? root.blue : root.accent
                               opacity: bw ? 0.35 : 1 }
                        Rectangle { visible: un.s.last === parent.m; anchors.horizontalCenter: parent.horizontalCenter; y: 76; width: 14; height: 6; color: "black" }
                        Rectangle { visible: parent.v === 0 && un.legalMoves.indexOf(parent.m) >= 0 && un.s.t === 1; anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: "#999" }
                        Rectangle { visible: un.hintMove === parent.m; anchors.centerIn: parent; width: 76; height: 76; radius: 8; color: "transparent"; border.width: 8; border.color: root.accent }
                        MouseArea { anchors.fill: parent; onClicked: un.tap(parent.m) } } }
                Text { visible: bw === 1 || bw === 2; anchors.centerIn: parent; text: bw === 1 ? "X" : "O"; font.family: root.sans; font.pixelSize: root.fs(220); font.weight: Font.Bold
                       color: bw === 1 ? root.blue : root.accent; opacity: 0.85 }
            } }
        // winning line across the big board
        Rectangle { visible: un.wline.length === 3; color: "black"; height: 10; radius: 5
            readonly property real ax: un.wline.length ? (un.wline[0] % 3) * 294 + 135 : 0
            readonly property real ay: un.wline.length ? Math.floor(un.wline[0] / 3) * 294 + 135 : 0
            readonly property real bx: un.wline.length ? (un.wline[2] % 3) * 294 + 135 : 0
            readonly property real by: un.wline.length ? Math.floor(un.wline[2] / 3) * 294 + 135 : 0
            x: ax; y: ay - 5; width: Math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay)); transformOrigin: Item.Left
            rotation: Math.atan2(by - ay, bx - ax) * 180 / Math.PI }
    }
    Row { anchors.bottom: parent.bottom; spacing: 24; anchors.horizontalCenter: parent.horizontalCenter
        Btn { width: un.hintOn ? 270 : 417; label: un.names[un.level]; onClicked: { un.level = (un.level + 1) % 3; un.save() } }
        Btn { width: 270; visible: un.hintOn; label: root.t("Hint"); dim: un.s.w !== 0 || un.s.t !== 1; onClicked: un.showHint() }
        Btn { width: un.hintOn ? 270 : 417; label: root.t("New game"); filled: un.s.w !== 0; onClicked: un.reset() } }
}

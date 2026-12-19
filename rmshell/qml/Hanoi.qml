import QtQuick
import "HintsGames.js" as HG
Item {
    id: hn
    property int n: 4
    property var pegs: [[], [], []]
    property int sel: -1
    property int moves: 0
    property var best: ({})
    property int hints: 0
    property int hintFrom: -1            // peg to take the top disk from, -1 = no hint shown
    property int hintTo: -1
    property string hintText: ""
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property int minMoves: Math.pow(2, n) - 1
    readonly property bool solved: pegs[2].length === n
    function clearHint() { hintFrom = -1; hintTo = -1; hintText = "" }
    function giveHint() {
        if (solved) return
        var m = HG.hanoiMove(pegs, 2)
        if (!m) return
        hintFrom = m.from; hintTo = m.to; hints++; hintTimer.restart()
        hintText = root.t("Move disk %1 from %2 to %3", m.disk, "ABC".charAt(m.from), "ABC".charAt(m.to))
    }
    function reset() { clearHint(); hints = 0; var a = []; for (var i = n; i >= 1; i--) a.push(i); pegs = [a, [], []]; sel = -1; moves = 0 }
    function tap(p) {
        if (solved) return
        clearHint()
        if (sel < 0) { if (pegs[p].length) sel = p; return }
        if (sel === p) { sel = -1; return }
        var s = pegs[sel], t = pegs[p]
        if (t.length && t[t.length - 1] < s[s.length - 1]) { sel = -1; return }
        var np = [pegs[0].slice(), pegs[1].slice(), pegs[2].slice()]
        np[p].push(np[sel].pop()); pegs = np; sel = -1; moves++
        if (solved) { var o = JSON.parse(JSON.stringify(best)), k = String(n)
            if (!o[k] || moves < o[k]) { o[k] = moves; best = o; sys.writeData("hanoi", JSON.stringify(o)) } }
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: hn.clearHint() }
    Component.onCompleted: { if (startPage.indexOf("#hint") >= 0) Qt.callLater(giveHint); try { best = JSON.parse(sys.readData("hanoi") || "{}") } catch (e) {} reset() }
    AppHeader { id: hd; title: root.t("Tower of Hanoi"); note: root.t("%1 MOVES", hn.moves) }
    Rectangle { id: box; anchors.top: hd.bottom; anchors.topMargin: 40; width: 858; height: 760; radius: 20; color: "white"; border.color: "black"; border.width: 4
        Repeater { model: 3
            Item { id: col; readonly property int pi: index; x: 12 + index * 278; y: 0; width: 278; height: 760
                Rectangle { x: 139 - 9; y: 90; width: 18; height: 590; radius: 6; color: hn.sel === col.pi ? root.blue : "#444" }
                Rectangle { x: 14; y: 680; width: 250; height: 14; radius: 5; color: "black" }
                Rectangle { visible: hn.hintTo === col.pi; x: 8; y: 40; width: 262; height: 656; radius: 14; color: "transparent"; border.width: 6; border.color: "black" }
                Repeater { model: hn.pegs[col.pi]
                    Rectangle { readonly property int lvl: index
                        width: 60 + modelData * (190 / hn.n); height: Math.min(64, 560 / hn.n - 4); radius: 10
                        x: 139 - width / 2; y: 680 - (lvl + 1) * (height + 4)
                        color: ["#f7d0d2", "#fbe8bf", "#d6eedc", "#cfe0f7", "#f7d0d2", "#fbe8bf", "#d6eedc", "#cfe0f7"][modelData - 1]
                        border.color: hn.sel === col.pi && lvl === hn.pegs[col.pi].length - 1 ? root.blue : "black"
                        border.width: hn.sel === col.pi && lvl === hn.pegs[col.pi].length - 1 ? 7 : hn.hintFrom === col.pi && lvl === hn.pegs[col.pi].length - 1 ? 8 : 3
                        Text { anchors.centerIn: parent; text: modelData; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold } } }
                Text { y: 704; width: 278; horizontalAlignment: Text.AlignHCenter; text: ["A", "B", "C"][index]; font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
                       color: index === 2 ? root.green : "black" }
                MouseArea { anchors.fill: parent; onClicked: hn.tap(col.pi) } } }
    }
    Serif { id: msg; anchors.top: box.bottom; anchors.topMargin: 26; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(48); font.weight: Font.DemiBold
            color: hn.solved ? root.green : "black"
            text: hn.hintText !== "" ? hn.hintText : hn.solved ? (hn.moves === hn.minMoves ? root.t("Perfect: %1 moves!", hn.moves) : root.t("Solved in %1 moves", hn.moves)) : (hn.sel >= 0 ? root.t("Now tap the target peg") : root.t("Move the tower to peg C")) }
    Caps { id: stats; anchors.top: msg.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; color: "#555"; font.pixelSize: root.fs(22)
           text: root.t("MINIMUM %1", hn.minMoves) + (hn.best[String(hn.n)] ? " · " + root.t("BEST %1", hn.best[String(hn.n)]) : "") + (hn.solved && hn.hints > 0 ? " · " + (hn.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", hn.hints)) : "") }
    Row { anchors.top: stats.bottom; anchors.topMargin: 24; spacing: 12
        Repeater { model: [3, 4, 5, 6, 7, 8]
            Btn { width: 128; label: modelData; filled: hn.n === modelData; onClicked: { hn.n = modelData; hn.reset() } } } }
    Row { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 24
        Btn { visible: hn.hintsOn; width: 360; label: root.t("Hint"); dim: hn.solved; onClicked: hn.giveHint() }
        Btn { width: 360; label: root.t("Restart"); onClicked: hn.reset() } }
}

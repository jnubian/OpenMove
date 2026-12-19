import QtQuick
import "Mahjong.js" as M
Item {
    id: mj
    // 20 tile faces, 4 of each: three coloured number suits 1–6 + two symbol rows
    readonly property var faces: ["1", "2", "3", "4", "5", "6", "1", "2", "3", "4", "5", "6", "★", "♪", "♠", "♥", "♦", "♣", "●", "■"]
    readonly property var faceColor: ["#d4141c", "#d4141c", "#d4141c", "#d4141c", "#d4141c", "#d4141c", "#1f5fbf", "#1f5fbf", "#1f5fbf", "#1f5fbf", "#1f5fbf", "#1f5fbf",
                                      "#e09a00", "#8e44ad", "#222", "#d4141c", "#d4141c", "#222", "#178a3c", "#1f5fbf"]
    property var tiles: []                    // {l, r, c, f, gone}
    property int sel: -1
    property int hintA: -1
    property int hintB: -1
    property int pairs: 0
    property int hints: 0
    property string hintText: ""
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property real tw: 136
    readonly property real th: 150
    function layout() { return M.layout() }
    function free(t, list) { return M.free(t, list) }
    function deal(positions) {                // assign faces by reverse-removing free pairs, so a solution exists
        for (var tries = 0; tries < 50; tries++) {
            var ps = positions.map(function(p) { return { l: p.l, r: p.r, c: p.c, f: -1, gone: false } })
            var bag = []; for (var k = 0; k < ps.length / 2; k++) bag.push(k % 20)
            for (var i = bag.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = bag[i]; bag[i] = bag[j]; bag[j] = t }
            var ok = true
            for (var b = 0; b < bag.length; b++) {
                var fr = ps.filter(function(x) { return mj.free(x, ps) })
                if (fr.length < 2) { ok = false; break }
                var a = fr.splice(Math.floor(Math.random() * fr.length), 1)[0], c2 = fr[Math.floor(Math.random() * fr.length)]
                a.f = bag[b]; c2.f = bag[b]; a.gone = true; c2.gone = true
            }
            if (ok) { ps.forEach(function(x) { x.gone = false }); return ps }
        }
        return null
    }
    function clearHint() { hintA = hintB = -1; hintText = "" }
    function newGame() { tiles = deal(layout()); sel = -1; pairs = 0; hints = 0; clearHint() }
    function shuffleLeft() { var rest = tiles.filter(function(t) { return !t.gone }); var d = deal(rest); if (!d) { hintText = root.t("Shuffle can't help here. Start a new game."); return }
        var all = tiles.map(function(t) { return t.gone ? t : null }).filter(function(t) { return t }); tiles = all.concat(d); sel = -1; clearHint() }
    function tap(i) {
        var t = tiles[i]; if (!free(t, tiles)) return
        clearHint()
        if (sel < 0 || sel === i) { sel = sel === i ? -1 : i; return }
        if (tiles[sel].f === t.f) { var a = tiles.slice(); a[sel] = Object.assign({}, a[sel], { gone: true }); a[i] = Object.assign({}, a[i], { gone: true }); tiles = a; sel = -1; pairs++ }
        else sel = i
    }
    function hint() {
        var h = M.hint(tiles)
        if (!h) { hintA = hintB = -1; hintText = root.t("No hint: no free matching pair. Shuffle or start again."); return }
        hintA = h.a; hintB = h.b; hints++; hintTimer.restart()
        hintText = h.freed > 0 ? (h.win ? root.t("Take the two ringed tiles (frees %1)", h.freed) : root.t("Try the two ringed tiles (frees %1)", h.freed))
                               : (h.win ? root.t("Take the two ringed tiles") : root.t("Try the two ringed tiles"))
    }
    readonly property int remaining: tiles.filter(function(t) { return !t.gone }).length
    readonly property bool stuck: tiles.length > 0 && M.status(tiles) === "stuck"
    Timer { id: hintTimer; interval: 8000; onTriggered: mj.clearHint() }
    Component.onCompleted: { newGame(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(hint) }
    AppHeader { id: hd; title: root.t("Mahjong"); note: mj.stuck ? root.t("NO PAIRS LEFT") : mj.remaining === 0 && mj.hints > 0 ? root.t("CLEARED") + " · " + (mj.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", mj.hints)) : root.t("%1 TILES LEFT", mj.remaining) }
    Item {
        id: board; anchors.top: hd.bottom; anchors.topMargin: 20; width: 858; height: 8 * mj.th + 30
        Repeater { model: mj.tiles
            Rectangle {
                visible: !modelData.gone
                readonly property bool isFree: mj.free(modelData, mj.tiles)
                x: modelData.c * (mj.tw + 4) + 16 - modelData.l * 12; y: modelData.r * (mj.th + 4) + 26 - modelData.l * 14; z: modelData.l
                width: mj.tw; height: mj.th; radius: 12
                color: mj.sel === index ? "#fff0b3" : (mj.hintA === index || mj.hintB === index) ? "#dcefe1" : modelData.l === 2 ? "#ffffff" : modelData.l === 1 ? "#f6f6f6" : "#ececec"
                border.width: mj.sel === index ? 6 : (mj.hintA === index || mj.hintB === index) ? 8 : 3
                border.color: mj.sel === index ? root.amber : isFree || mj.hintA === index || mj.hintB === index ? "black" : "#aaa"
                Rectangle { anchors.left: parent.right; anchors.top: parent.top; anchors.topMargin: 6; width: 5 + modelData.l * 5; height: parent.height - 6; color: ["#999", "#666", "#333"][modelData.l] }
                Rectangle { anchors.top: parent.bottom; anchors.left: parent.left; anchors.leftMargin: 6; height: 5 + modelData.l * 5; width: parent.width + modelData.l * 5; color: ["#999", "#666", "#333"][modelData.l] }
                Row { x: 8; y: 8; spacing: 4; visible: modelData.l > 0
                    Repeater { model: modelData.l; Rectangle { width: 10; height: 10; radius: 5; color: "#888" } } }
                Text { anchors.centerIn: parent; text: mj.faces[modelData.f] || ""; color: mj.faceColor[modelData.f] || "black"; opacity: parent.isFree ? 1 : 0.6
                       font.family: modelData.f < 12 ? root.serif : "Noto Sans"; font.weight: Font.DemiBold; font.pixelSize: modelData.f < 12 ? 90 : 70 }
                MouseArea { anchors.fill: parent; onClicked: mj.tap(index) } } }
    }
    Serif { anchors.bottom: ctl.top; anchors.bottomMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; font.pixelSize: root.fs(32); font.weight: Font.DemiBold
            color: mj.remaining === 0 ? root.green : mj.stuck ? root.accent : mj.hintText !== "" ? "black" : "#777"
            text: mj.remaining === 0 ? root.t("Cleared!") : mj.hintText !== "" ? mj.hintText : mj.stuck ? root.t("No pairs left. Shuffle or start again.") : root.t("Match free tiles (nothing on top, a free side)") }
    Row { id: ctl; anchors.bottom: parent.bottom; spacing: 18
        Btn { visible: mj.hintsOn; width: 274; label: root.t("Hint"); dim: mj.remaining === 0; onClicked: mj.hint() }
        Btn { width: 274; label: root.t("Shuffle"); filled: mj.stuck; onClicked: mj.shuffleLeft() }
        NewBtn { width: 274; caption: root.t("New game"); filledWhen: mj.remaining === 0; busy: mj.pairs > 0 && mj.remaining > 0; onConfirmed: mj.newGame() } }
}
